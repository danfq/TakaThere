import { execFileSync } from "node:child_process"
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { stdin, stdout } from "node:process"
import { createInterface } from "node:readline/promises"
import { applyBump, commitsSince, lastTag, releasable, resolveBump } from "@danfq/nextver"
import { changes, noreplyLogin, renderNotes, type Change } from "./notes"

/**
 * cuts a release from main: syncs with the remote, bumps the version with nextver,
 * commits and tags it, builds the notarized dmg and pkg, pushes both and publishes them on github
 * everything is built before the push, so a failed build or notarization never leaves a half release
 */

const BRANCH = "main"
const REMOTE = "origin"
const PLIST = "Resources/Info.plist"

/**
 * run a command and return its output
 *
 * @param command command
 * @param args arguments
 *
 * @returns {string} trimmed output
 */
const run = (command: string, ...args: string[]): string =>
  execFileSync(command, args, { encoding: "utf8" }).trim()

/**
 * run a command with its output shown
 *
 * @param command command
 * @param args arguments
 */
const loud = (command: string, ...args: string[]) => void execFileSync(command, args, { stdio: "inherit" })

/**
 * run git and return its output
 *
 * @param args git arguments
 *
 * @returns {string} trimmed output
 */
const git = (...args: string[]): string => run("git", ...args)

// one reader for every answer, it buffers lines so piped answers are not lost between questions
const prompt = createInterface({ input: stdin, output: stdout })
const answers = prompt[Symbol.asyncIterator]()

let closed = false
prompt.once("close", () => (closed = true))

/**
 * print a message and exit with an error
 *
 * @param message what went wrong
 *
 * @returns {never} never
 */
const fail = (message: string): never => {
  console.error(`\nrelease: ${message}`)
  prompt.close()
  process.exit(1)
}

/**
 * ask a yes or no question, no unless answered yes
 *
 * @param question question
 *
 * @returns {Promise<boolean>} whether the answer was yes
 */
const confirm = async (question: string): Promise<boolean> => {
  stdout.write(`${question} [y/N] `)

  const { value, done } = await answers.next()

  return !done && /^y(es)?$/i.test(String(value).trim())
}

/**
 * the app version in Info.plist
 *
 * @returns {string} version
 */
const readVersion = (): string => run("/usr/libexec/PlistBuddy", "-c", "Print :CFBundleShortVersionString", PLIST)

/**
 * set the app version in Info.plist
 *
 * @param version new version
 */
const writeVersion = (version: string) => void run("plutil", "-replace", "CFBundleShortVersionString", "-string", version, PLIST)

/**
 * let the user edit the release notes in git's editor
 *
 * @param notes generated notes
 * @param dir temporary directory for the file
 *
 * @returns {string} edited notes
 */
const editNotes = (notes: string, dir: string): string => {
  const file = join(dir, "notes.md")
  writeFileSync(file, notes)

  // the editor needs the terminal to itself, piped answers may have closed the reader already
  if (!closed) prompt.pause()

  try {
    // run through a shell like git does, the editor may carry its own arguments
    execFileSync("sh", ["-c", `${git("var", "GIT_EDITOR")} "$1"`, "sh", file], { stdio: "inherit" })
  } catch {
    fail("the editor exited with an error, nothing was changed")
  } finally {
    if (!closed) prompt.resume()
  }

  const edited = readFileSync(file, "utf8").trim()
  if (!edited) fail("the release notes are empty, nothing was changed")

  return `${edited}\n`
}

/**
 * the repository on github, from the origin remote
 *
 * @returns {string} e.g. danfq/takathere
 */
const repository = (): string => {
  const name = git("remote", "get-url", REMOTE).match(/github\.com[:/](.+?)(?:\.git)?$/)?.[1]

  return name ?? fail(`${REMOTE} is not on github`)
}

/**
 * the notes github shows, with every commit and its author linked
 *
 * @param list commits in the release
 * @param name repository
 *
 * @returns {string} notes
 */
const linkedNotes = (list: Change[], name: string): string => {
  const logins = new Map<string, string | null>()

  for (const change of list) {
    const { email } = change.author
    if (logins.has(email)) continue

    // the api links a commit to its author's account, emails nobody claimed have none
    let login = noreplyLogin(email)

    if (!login) {
      try {
        login = run("gh", "api", `repos/${name}/commits/${change.sha}`, "--jq", ".author.login") || null
      } catch {
        login = null
      }
    }

    logins.set(email, login)
  }

  return renderNotes(list, { repository: `https://github.com/${name}`, logins })
}

/**
 * bring local main and the remote in line, asking before anything changes
 * local commits are pushed with the release
 */
const sync = async () => {
  if (git("rev-parse", "--abbrev-ref", "HEAD") !== BRANCH) fail(`switch to ${BRANCH} first`)
  if (git("status", "--porcelain")) fail("commit or stash your changes first")

  console.log(`Fetching ${REMOTE}...`)
  git("fetch", "--quiet", "--tags", "--force", REMOTE, BRANCH)

  const upstream = `${REMOTE}/${BRANCH}`
  const ahead = Number(git("rev-list", "--count", `${upstream}..HEAD`))
  const behind = Number(git("rev-list", "--count", `HEAD..${upstream}`))

  if (!ahead && !behind) {
    console.log(`${BRANCH} matches ${upstream}.`)
    return
  }

  if (ahead && !behind) {
    if (!(await confirm(`${BRANCH} is ${ahead} commit(s) ahead of ${upstream}. Push them with the release?`)))
      fail("cancelled")

    return
  }

  if (!ahead && behind) {
    if (!(await confirm(`${BRANCH} is ${behind} commit(s) behind ${upstream}. Pull them?`))) fail("cancelled")

    loud("git", "merge", "--ff-only", upstream)
    return
  }

  if (
    !(await confirm(
      `${BRANCH} and ${upstream} diverged. Rebase onto ${upstream} and push your commits with the release?`
    ))
  )
    fail("cancelled")

  try {
    loud("git", "rebase", upstream)
  } catch {
    git("rebase", "--abort")
    fail("the rebase hit conflicts and was aborted, resolve it by hand")
  }
}

/**
 * bump, commit, tag, build, push and publish the release
 */
const cut = async () => {
  // certificates and notary credentials first, a release should never stop halfway
  try {
    loud("scripts/package.sh", "--check")
  } catch {
    fail("fix the signing setup above first, nothing was changed")
  }

  const cwd = process.cwd()
  const previous = await lastTag("v", cwd)
  const commits = releasable(await commitsSince(previous, cwd))

  if (!commits.length) {
    console.log(`\nNothing to release since ${previous ?? "the first commit"}.`)
    return
  }

  // the first release ships the version in Info.plist as is, it matches the app store
  const current = readVersion()
  const bump = resolveBump(commits)
  const version = previous === null ? current : applyBump(current, bump)
  const tag = `v${version}`
  const list = changes(previous).filter((change) => !/^chore(\(release\))?: release v/.test(change.subject))

  let notes = renderNotes(list)

  console.log(
    `\n${current} -> ${version} (${previous === null ? "first release" : bump}, ${commits.length} commits)\n`
  )
  console.log(notes)

  const dir = mkdtempSync(join(tmpdir(), "takathere-release-"))
  const before = git("rev-parse", "HEAD")

  /**
   * undo the local release commit and tag
   *
   * @param message what went wrong
   *
   * @returns {never} never
   */
  const undo = (message: string): never => {
    try {
      git("tag", "--delete", tag)
    } catch {}

    git("reset", "--hard", before)
    return fail(`${message}, the release commit and tag were undone locally`)
  }

  try {
    // squashed pull requests can carry titles that read badly in the notes
    if (await confirm("Edit the release notes first?")) {
      notes = editNotes(notes, dir)
      console.log(`\n${notes}`)
    }

    if (!(await confirm(`Release ${tag}?`))) fail("cancelled, nothing was changed")

    if (version !== current) {
      writeVersion(version)
      git("commit", "--quiet", "--message", `chore: release ${tag}`, "--", PLIST)
    }

    // the tag carries the plain notes, verbatim or git takes the markdown headings for comments
    const message = join(dir, "tag.md")
    writeFileSync(message, notes)
    git("tag", "--annotate", "--cleanup=verbatim", tag, "--file", message)

    // built from the release commit, so the build number and version match the tag
    try {
      loud("scripts/package.sh")
    } catch {
      undo("the build or notarization failed")
    }

    try {
      // both or neither, a tag without its commit on main would release nothing
      loud("git", "push", "--atomic", REMOTE, BRANCH, tag)
    } catch {
      undo("the push failed")
    }

    const name = repository()
    const published = join(dir, "release.md")
    writeFileSync(published, notes === renderNotes(list) ? linkedNotes(list, name) : notes)

    const files = [`build/TakaThere-${version}.dmg`, `build/TakaThere-${version}.pkg`]

    try {
      loud("gh", "release", "create", tag, "--title", tag, "--notes-file", published, "--verify-tag", ...files)
    } catch {
      // the tag is public by now, so publishing is retried by hand instead of undone
      fail(`${tag} is pushed, but publishing failed. Retry with:\n\n  gh release create ${tag} --title ${tag} --generate-notes ${files.join(" ")}`)
    }

    console.log(`\nReleased ${tag}: https://github.com/${name}/releases/tag/${tag}`)
  } finally {
    rmSync(dir, { recursive: true, force: true })
  }
}

try {
  await sync()
  await cut()
} finally {
  prompt.close()
}
