# Hosting multiple app ideas in one codebase

Goal: try many app ideas without pushing to many repos. Each idea gets its own domain on the server but lives in this one Rails app.

Decision: the first app (`one`) will be a **Rails engine**, since it will need a fair amount of code.

## Overview

1. Caddy proxies every domain to the same Rails process, passing the `Host` header through.
2. Rails routes on host: a host constraint mounts the right engine (or route file) for each domain.
3. Each idea is an engine under `engines/<name>/`. Shared things (accounts, auth, mailers) live in the host app.

## Caddy

Don't rewrite domains to paths. Rails would then generate `/one/search`-style links, and URLs and redirects get ugly. Pass the host through and route on it in Rails.

```caddy
awesomeappone.com, www.awesomeappone.com {
    reverse_proxy localhost:3000
}

otheridea.io {
    reverse_proxy localhost:3000
}
```

Caddy issues certificates automatically for each domain.

(If a rewrite is ever wanted anyway: `rewrite * /one{uri}` inside the site block.)

## Routes

### Mounting an engine per domain

```ruby
# config/routes.rb
Rails.application.routes.draw do
  constraints(host: /(^|\.)awesomeappone\.(com|localhost)$/) do
    mount One::Engine, at: "/"
  end

  # fallback: landing page for everything else
  root "home#index"
end
```

### Alternative: `draw` helper with per-app route files

Lighter weight than an engine. Good for small ideas, and the pattern GitLab uses.

```ruby
# config/initializers/route_drawing.rb
class ActionDispatch::Routing::Mapper
  def draw(name)
    instance_eval(File.read(Rails.root.join("config/routes/#{name}.rb")))
  end
end
```

```ruby
# config/routes.rb
constraints(host: /awesomeappone\.(com|localhost)$/) do
  scope module: :one, as: :one do
    draw :one   # loads config/routes/one.rb
  end
end
```

A lambda constraint with a registry also works:

```ruby
APPS = { "awesomeappone.com" => :one, "otheridea.io" => :two }
constraints(->(req) { APPS[req.host] == :one }) { ... }
```

## Engines

Layout:

```
engines/one/
  app/controllers/one/
  app/models/one/
  app/views/one/
  config/routes.rb
  db/migrate/
  lib/one/engine.rb
  one.gemspec
```

Reference it from the main `Gemfile` with `gem "one", path: "engines/one"`.

Use `isolate_namespace One` in the engine so its routes, helpers and tables don't collide with other apps. Prefix table names (`one_appointments`) to avoid collisions in the shared DB. Ideas are also easy to extract into their own repo later.

## Sharing models across engines (e.g. `Account`)

Engines run inside the host app, share its database and can use its models. One `app/models/account.rb` can handle logins for every engine.

With an isolated engine, constants resolve inside the engine namespace first. Reference host classes with a leading `::`:

```ruby
module One
  class Appointment < ApplicationRecord
    belongs_to :account, class_name: "::Account"
  end
end
```

Controllers: have the engine's base controller inherit from the host's so it picks up shared auth:

```ruby
# engines/one/app/controllers/one/application_controller.rb
module One
  class ApplicationController < ::ApplicationController
  end
end
```

Or set `config.parent_controller = "::ApplicationController"` inside the engine class. Then `current_account` and `authenticate_account!` defined on the host's `ApplicationController` work in every engine.

Other notes:

- **Host route helpers inside an engine:** use `main_app.some_path`.
- **Engine route helpers from the host:** use `one.some_path`.
- **Engine-specific tables:** reference `accounts` by foreign key. Keep the host app from depending on engine models, so engines stay removable.

## Auth and cookies

Cookies are per-domain. Logging in on `awesomeappone.com` does **not** log you in on `otheridea.io`, even though both use the same `Account` model.

- If each idea has its own audience, this is fine: users sign in per site.
- For real single sign-on across domains, you need a redirect-based flow (e.g. a central login domain that hands back a signed token). Don't start there.
- Subdomains of one domain (`one.example.com`, `two.example.com`) can share a session cookie with `domain: ".example.com"` in the session store.

## Gotchas

- **Dev domains:** `awesomeappone.localhost:3000` resolves to 127.0.0.1 in Chrome and Firefox without `/etc/hosts` edits. Add `config.hosts << /.*\.localhost/` in `config/environments/development.rb`.
- **Production hosts:** the `config.hosts` allowlist applies in production too. Add each real domain, or requests get blocked.
- **Layouts:** give each engine its own layout (`one/layouts/application`) so the apps look separate.
- **Migrations:** engine migrations must be copied or appended to the host's migration paths. Add an initializer in the engine that appends `db/migrate` to `app.config.paths["db/migrate"]`.

## Next steps

- [ ] Generate the engine: `bin/rails plugin new engines/one --mountable`
- [ ] Add it to the `Gemfile` and mount it with a host constraint
- [ ] Point the engine's base controller at `::ApplicationController`
- [ ] Add Caddy site block and DNS for the first domain
