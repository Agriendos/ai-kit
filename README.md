# ai-kit

A small bash kit that sets up your AI coding tools (Claude Code, Codex CLI, Gemini CLI, OpenCode, Hermes, or any other) with who you are, how to hand cheap work to helper AIs, and a few useful skills and sub-agents.
One command, a few plain questions, and every question can be skipped with Enter.

## Install (about 5 minutes)

You need `bash`, `curl`, `jq` and `git`. Works on Linux and WSL (macOS likely, untested).

```bash
git clone https://github.com/Agriendos/ai-kit.git
cd ai-kit
./setup.sh
```

If `ai-kit` is not found afterwards, add `~/.local/bin` to your PATH, or run `./ai-kit` from the clone.

Setup ends with a health check. Then try saying to your AI: "summarise this log with Gemini", "handoff", or "use the researcher to compare X and Y".

## What the questions mean

| Question | Why it matters |
|---|---|
| Your name, your job or role | Written into your AI's rules file so it knows who it is working for. |
| How technical are you? | beginner, comfortable or developer: sets how much the AI explains. |
| What should the AI be for you? | One line, in your own words. |
| Reply style? | short or detailed. |
| Which AI tools do you use? | Pick any. Nothing is installed for tools you do not pick. "other" writes files to `~/.config/ai-kit/out/` and tells you where to point your tool. |
| Use Google's free Gemini tier for bulk reading? | Lets your AI hand big reading jobs to Gemini. Needs a free API key from aistudio.google.com. |
| Add a fallback AI for offloading? | none, a local one (Ollama, LM Studio, llama.cpp...) or any OpenAI-compatible API provider. Asks for address, model and key. |
| Can it see your private data? | Marks the fallback as safe (or not) for private material. |

Re-run `./setup.sh` any time; your current answers are shown as defaults.

## Commands

```bash
ai-kit setup             # same as ./setup.sh
ai-kit doctor            # check files, config and that each AI answers
ai-kit doctor --offline  # same, without network calls
ai-kit update            # pull the latest version (fast-forward only), then re-install
ai-kit uninstall         # remove what ai-kit installed
ai-kit help
```

`ai-kit update` refuses to run while you have uncommitted changes in the clone (commit them first) and only fast-forwards.

## Shipped skills

- `offload`: hand cheap or bulk work to a helper AI (local or API).
- `session-handoff`: save and resume work across sessions and tools, or say "catch me up" for a 4-line status of a project.
- `m3e`: build web pages in Material 3 Expressive style: a vanilla CSS kit, optional JS (snackbar, swipe actions, drag-to-reorder), a starter page and a seed-colour theme generator (needs Node).

## Suggested extra skills (not shipped)

Third-party, MIT-licensed, plain text. Read them before installing, and copy only the folders you want into your tool's skills folder (Claude Code: `~/.claude/skills/`).

- [backnotprop/pstack](https://github.com/backnotprop/pstack) (Lauren Tan): `create-verification-skill` writes a project-specific skill that launches your app, drives it like a user and keeps the evidence; `maintain-verification-skill` keeps it current.
- [emilkowalski/skills](https://github.com/emilkowalski/skills): web animation. `animate`, `interrupt-ui`, `animation-performance` and `review-animations` are the core set; much of the code is React (Motion), but the CSS and easing guidance applies anywhere.

Every skill that can trigger itself adds its description to each session. To keep sessions lean, add `disable-model-invocation: true` to a skill's header so it runs only when you call it by name.

## Privacy and safety

- Your answers and keys live in `~/.config/ai-kit/config` (mode 600), never in the repo. Keys are never put on a command line, and your AI is never told to read that file.
- Gemini free-tier prompts may be used by Google, so nothing private goes there. `offload.sh --private` refuses any provider you have not marked as allowed to see private data, and a built-in secret scan (key and token patterns, `password:`/`token=` lines, private keys, emails) refuses cloud providers when content looks sensitive. The scan is best-effort, not a guarantee: use `--private` for anything sensitive.
- Existing rules files are never overwritten blindly: the first run makes a `.ai-kit-backup` of each one.
- ai-kit only writes between `<!-- ai-kit:start -->` and `<!-- ai-kit:end -->` in your rules files. Your own text outside that block is never touched.
- Uninstall removes only what ai-kit installed. Backups are kept and never restored over your later edits.

## Re-running and customising

Running setup or `ai-kit update` again overwrites files ai-kit installed: its skills, agents and its marked block. To customise a skill or agent, copy it under a new name and edit the copy.

## Make a private copy (for work or private tweaks)

GitHub cannot privately fork a public repo, so do this instead. Create an empty private repository on GitHub or Azure DevOps, then:

```bash
git clone https://github.com/Agriendos/ai-kit.git
cd ai-kit
git remote rename origin upstream
git remote add origin <your-private-repo-url>
git push -u origin main
```

`ai-kit update` pulls from `upstream` when that remote exists (otherwise `origin`), on your current branch, so you keep receiving improvements.

## Adding a skill

Create `skills/<name>/SKILL.md` in your clone with a short header (`name:` and `description:` saying when to use it), then the instructions. Run `ai-kit setup` to install it for your chosen tools. Optional helper scripts go in `skills/<name>/scripts/`. Do not reuse a shipped name unless you want it overwritten.

## Licence

MIT. See `LICENSE`.
