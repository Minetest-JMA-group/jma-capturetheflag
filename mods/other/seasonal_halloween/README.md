# seasonal_halloween

## Pumpkin shop API

Mods that depend on `seasonal_shop` can configure it with
`seasonal_shop.configure(config)` and add catalogue entries with
`seasonal_shop.register_item(item)`. Configuration provides the title, page
ID, command, currency metadata, description, and an optional purchase
completion callback. Each item must provide:

- `field`, `name`, `desc`, and a `preview` (`{type = "image", image = "..."}`
  or `{mesh = "...", textures = "..."}`)
- `get_price()`, `is_owned(player)`, and `grant(player)` functions
- `already_owned_msg` and `success_msg` strings

The shop is available while the JMA Hallows event is active.