# AI coding guidance

GitHub Copilot and Pi share the same repository instructions and Agent Skills:

```text
.github/
  copilot-instructions.md
  skills/
    bicep-change/SKILL.md
    secure-ingress-review/SKILL.md
    deployment-preflight/SKILL.md
.pi/
  settings.json
  APPEND_SYSTEM.md
```

## GitHub Copilot

`.github/copilot-instructions.md` supplies repository-wide instructions. Each directory under `.github/skills/` contains an Agent Skills-compatible `SKILL.md` with a name, routing description, and task workflow. Skill availability depends on the Copilot client and its support/settings for Agent Skills.

## Pi

Start Pi from the repository root and grant project trust after reviewing these files.

- `.pi/settings.json` adds `../.github/skills` to skill discovery. Resource paths resolve relative to `.pi/`, not the repository root.
- `.pi/APPEND_SYSTEM.md` tells Pi to read `.github/copilot-instructions.md` before working. It appends guidance without replacing Pi's default system prompt.
- This adds the shared skill location; it does not disable Pi's global skills or default discovery locations. No project `.agents/` directory is needed.
- If you already have a user-level `APPEND_SYSTEM.md`, note that Pi's project file takes precedence over that file; they are not combined.

Run `/reload` in an existing Pi session after changing the configuration or guidance. Check startup diagnostics and skill discovery; invoke `/skill:bicep-change`, `/skill:secure-ingress-review`, or `/skill:deployment-preflight` to explicitly load a skill.

Keep substantive instructions in `.github/` and the Pi files limited to adapter configuration. Neither instructions nor skills provide a technical sandbox or permission enforcement; review agent commands before approving Azure changes.
