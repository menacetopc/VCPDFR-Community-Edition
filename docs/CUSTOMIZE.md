# Making VCPDFR your own

As with LSPDFR, you can change settings, add modules and add calls without touching the files of the mod. Everything of yours is in one folder that no update overwrites:

```text
scripts/lib/vcpdfr_custom/
  settings.luau      other values, and the list of your modules. The launcher creates it once
  my_module.luau     code of your own, as many files as you like
```

There are four ways, from simple to complete:

| I want to | Use |
| --- | --- |
| change a number, a distance, a text list | `settings.luau`, below |
| change how something works, or add something that belongs to VCPDFR | a module, below |
| write callouts and plugins for others | the [plugin SDK](PLUGIN-SDK.md) |
| write a mod of my own that works together with VCPDFR | the [API](API.md) |

## Settings

```luau
return {
    settings = {
        CALLOUT_MIN_S = 60,
        CALLOUT_MAX_S = 180,
        REP = { arrest_ok = 5 },
    },
    modules = {},
}
```

All settings of all scripts, with their defaults and what they mean, are in [reference/SETTINGS.md](reference/SETTINGS.md).

- Tables with names, like `REP`, can be changed in part. Lists are replaced as a whole.
- A value of the wrong kind is left out and the default stays. An unknown name is reported. Look for `custom:` in `vise.log`.

## Modules

A module is a file that returns a function. Put its name into `modules`. A complete example is in [examples/custom/my_module.luau](../examples/custom/my_module.luau).

```luau
return function(kit)
    kit.after("frisk", function(_, record)
        kit.log("searched " .. record.name)
    end)
end
```

| In `kit` | What it does |
| --- | --- |
| `before(name, fn)` | runs before a function of the mod, with its arguments. Returning `false` skips the function |
| `after(name, fn)` | runs afterwards, with the result first and then the arguments. Returning something replaces the result |
| `replace(name, fn)` | takes the place of the function. `fn` gets the old function first |
| `on_tick(fn)` | `fn(me, dt)` every tick, also off duty. `me` is `nil` on loading screens |
| `add_action{ title, text, on_duty, action }` | a row on the radio page "Extensions" |
| `add_callout(id, call)` | a call of your own, fields as in [API.md](API.md) |
| `hint(title, text, seconds)` | a message on the screen |
| `add_xp(points, why)` | experience, also negative |
| `on_duty()`, `stop()` | the state: on duty or not, the current stop or `nil` |
| `call(name, signature, ...)` | a function of the game, returns `true` and the results, or `false` |
| `valid`, `pos`, `dist_between`, `vehicle_of`, `is_dead` | helpers for people and vehicles |
| `store.get(name)`, `store.set(name, value)` | values that are saved. Begin the names with your own prefix |
| `log(text)` | a line in `vise.log` |
| `C`, `V` | the shared tables of the mod: settings, and functions with the state |

The functions you can hook into are all listed in [reference/MODULES.md](reference/MODULES.md).

**Mistakes stay small.** A hook that fails is switched off and reported, the function of the mod goes on. After a failed `replace` the old function is back.

**Updates:** settings and `kit` stay as they are. The functions in `V` are the inside of the mod and may change; then your hook is reported in `vise.log` as unknown.
