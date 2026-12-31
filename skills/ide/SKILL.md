---
name: ide
description: Mulai game horor baru dari ide mentah, atau lanjutkan ide yang terhenti.
argument-hint: "[ide game]"
disable-model-invocation: true
allowed-tools: Read(~/.claude/plugins/cache/roblox-autopilot-horor/**), Bash(python "${CLAUDE_PLUGIN_ROOT}/templat/siapkan.py" *), PowerShell(python "${CLAUDE_PLUGIN_ROOT}/templat/siapkan.py" *), Bash(python "${CLAUDE_PLUGIN_ROOT}/dashboard/dashboard.py" *), PowerShell(python "${CLAUDE_PLUGIN_ROOT}/dashboard/dashboard.py" *)
---

Muat skill `roblox-autopilot-horor:game-director`, lalu jalankan perintah **ide** sesuai tabel "Sepuluh perintah" di sana. Cek syarat tahapnya dulu.

Masukan owner: $ARGUMENTS
