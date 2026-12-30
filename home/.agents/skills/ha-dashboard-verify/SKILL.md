---
name: ha-dashboard-verify
description: Use when you need to visually inspect the Home Assistant dashboard, verify a card or entity appears correctly after a config change, or check the current state of the HA UI on the local instance.
---

# Home Assistant Dashboard Verification

## Overview
Uses the Playwright MCP (headless browser) to navigate the local HA instance, screenshot dashboards, and inspect entity states. Credentials come from the project `.env` file. Playwright **persists the session**, so login only happens when the session expires.

## Credentials — `.env` file
Path: `~/Personal_Projects/home-assistant/.env`

| Key | Purpose |
|-----|---------|
| `HA_BASE_URL` | `http://homeassistant.local:8123` |
| `HA_TOKEN` | Long-lived API token (for REST calls) |
| `HA_USERNAME` | Web UI login username |
| `HA_PASSWORD` | Web UI login password |

Read them with Bash before starting:
```bash
source ~/Personal_Projects/home-assistant/.env
echo "$HA_BASE_URL $HA_USERNAME"
```

## Key Dashboard URLs
| Target | Path |
|--------|------|
| Overview (default) | `/lovelace/0` |
| Energy | `/energy` |
| History | `/history` |
| Developer Tools → States | `/developer-tools/state` |

Prepend `HA_BASE_URL` to each path.

## Procedure

### 1. Load Playwright tools
All Playwright tools are deferred — load before using:
```
ToolSearch: select:mcp__playwright__browser_navigate,mcp__playwright__browser_snapshot
ToolSearch: select:mcp__playwright__browser_take_screenshot,mcp__playwright__browser_wait_for
ToolSearch: select:mcp__playwright__browser_click,mcp__playwright__browser_fill_form
```

### 2. Read credentials from .env
```bash
source ~/Personal_Projects/home-assistant/.env
```
Variables needed: `HA_BASE_URL`, `HA_USERNAME`, `HA_PASSWORD`.

### 3. Navigate to HA
```
browser_navigate(url="${HA_BASE_URL}/lovelace/0")
```

### 4. Check login state via snapshot
Call `browser_snapshot()`. If the tree shows a **"Welcome home!" heading** with Username/Password textboxes, login is required:

```
browser_fill_form(fields=[
  {target: "textbox[name='username']", name: "Username", type: "textbox", value: "$HA_USERNAME"},
  {target: "textbox[name='password']", name: "Password", type: "textbox", value: "$HA_PASSWORD"}
])
browser_click(target: "button 'Log in'", element: "Log in button")
browser_wait_for(textGone: "Welcome home!")
```

If sidebar/entity cards are visible → already logged in, skip to step 5.

### 5. Navigate to target dashboard
```
browser_navigate(url="${HA_BASE_URL}/<path>")
browser_wait_for(time=2)
```

### 6. Inspect

**Read content** (entity names, states, errors — prefer this):
```
browser_snapshot()
```

**Visual screenshot** (layout verification):
```
browser_take_screenshot(type="png", filename="ha-dashboard.png")
```

## Reading the Snapshot
| Snapshot element | Meaning |
|-----------------|---------|
| `combobox` | A select / dropdown entity card |
| `"Unknown"` or `"Unavailable"` | Entity has an upstream error |
| `"Entity not available"` | entity_id not found or not loaded |
| Card title = entity friendly name | Card is wired correctly |

## Common Checks After Config Changes
| Check | Look for in snapshot |
|-------|---------------------|
| New template sensor | Friendly name + numeric/text value |
| New select entity | `combobox` with expected options list |
| Entity unavailable | `"unavailable"` next to entity name |
| Template error | `"Error"` or entity missing entirely |

## Tips
- Prefer `browser_snapshot()` over screenshots for reading state — it's faster and text-searchable
- Use `browser_take_screenshot()` when the user needs to see visual layout
- After `template/reload` or `homeassistant/reload_config_entry`, wait ~5s before navigating
- If cards are still loading, call `browser_wait_for(time=3)` and retry the snapshot
