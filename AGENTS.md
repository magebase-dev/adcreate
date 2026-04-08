# DO NOT WRITE FALLBACKS

Fail fast on unexpected states. Avoid compatibility shims, deprecated flags, and silent recovery paths.
If a route or action is not implemented yet, return explicit `501 not_implemented` responses.

Project: AutoPublish AI autonomous AI blogging, CMS publishing, and AI-search visibility platform

Primary stack:

- Phoenix + Elixir
- Ash Framework (`ash`, `ash_postgres`, `ash_json_api`)
- `ash_typescript` for generated TypeScript clients
- LiveView + LiveSvelte
- Supabase Postgres via `DATABASE_URL`
- Fly.io for managed Elixir deployment
- Cloudflare Worker + R2 + DNS + cache rules for CDN/edge delivery

## Product Surface Expectations

Preserve the workflow shape:

- research -> brief -> draft -> optimize -> review -> publish -> monitor -> iterate

Public route surface:

- `/`
- `/pricing`
- `/product-tour`
- `/ai-writer`
- `/auto-blogging`
- `/youtube-to-blog-post`
- `/ai-search-visibility`
- `/google-search-console`
- `/wordpress`
- `/shopify-ai-app`
- `/micro-tools`
- `/micro-tools/:slug`
- `/blog`
- `/blog/:slug`
- `/chatgpt-vs-autopublishai`
- `/privacy-policy`
- `/term-of-use`

App route surface:

- `/auth`
- `/onboarding`
- `/dashboard`
- `/dashboard/sites`
- `/dashboard/sites/new`
- `/dashboard/sites/:site_id`
- `/dashboard/keyword-research`
- `/dashboard/articles`
- `/dashboard/articles/new`
- `/dashboard/articles/:article_id`
- `/dashboard/youtube-to-blog`
- `/dashboard/auto-blogging`
- `/dashboard/ai-visibility`
- `/dashboard/analytics`
- `/dashboard/site-inspector`
- `/dashboard/micro-tools`
- `/dashboard/integrations`
- `/dashboard/integrations/:provider`
- `/dashboard/billing`
- `/dashboard/team`
- `/dashboard/settings`

API contract surface:

- Keep `/api/**` route inventory aligned with product specification.
- Keep `/rpc/run` and `/rpc/validate` enabled for `ash_typescript` generated clients.

## Business Positioning and Copy Guidance

AutoPublish AI is an autonomous AI blogging and publishing platform, but the site should never frame it as just an AI writer. The product story is the full workflow: research -> brief -> draft -> optimize -> review -> publish -> monitor -> iterate. Good copy makes that loop feel reliable, repeatable, and operational, not experimental.

The primary audience is SEO teams and agencies that manage multiple client sites. Secondary audiences are content leads, SEO managers, founders, and other operators who need one dashboard to run several blogs without hand-built publishing work. The site should speak to people responsible for traffic, rankings, publishing velocity, and client ROI, not to hobby bloggers or casual content creators.

The business model is priced per site, so the site should make the economics obvious. "Price per site. Profit per client." is the right mental model: every extra managed site should feel cheaper at higher tiers, and custom domains, seats, and capacity should read as scaling levers rather than isolated features. WordPress, Shopify, and Ghost are export destinations, but the managed blog platform is the headline product.

Marketing copy should lead with outcomes first: higher rankings, more traffic, more citations, faster publishing, and clearer visibility into what is working. When possible, use real proof points from the product such as Search Console data, rankings, AI citations in ChatGPT, Perplexity, and AI Overviews, and concrete workflow metrics. Avoid vague promises and never invent growth numbers; if proof is not available, say so plainly and show the next action that will create it.

The tone across the whole site should be direct, operational, and builder-focused. Use language that sounds like a system an SEO team can run, not hype about replacing humans. Keep the human review step visible and explicit, because the product promise is automation with control, not blind autonomy. Phrases like "fully managed", "one dashboard", "managed client blogs", and "AI search visibility" should recur; phrases like "revolutionary", "magic", or "replace your writers" should not.

When writing page copy, adapt the emphasis to the surface: landing pages should explain the problem and outcome, pricing should show the per-site math, product-tour pages should make the workflow obvious, and dashboard copy should be concise, task-oriented, and confidence-building. Each page should reuse the same vocabulary so the story stays coherent from first visit to onboarding to publish, with the agency and multi-site angle always visible.

## Repository Map

- `lib/autopublish_ai/**`: domain logic, Ash resources, repo, release tasks
- `lib/autopublish_ai_web/**`: endpoint, router, controllers, LiveViews, plugs, components
- `priv/repo/migrations/**`: schema migrations
- `assets/**`: Vite + Svelte + LiveSvelte client assets
- `.github/workflows/**`: CI/CD pipelines
- `infra/cloudflare/**`: worker and Wrangler config for R2/CDN/DNS/caching
- `fly.toml` + `Dockerfile`: Fly.io runtime/deployment

## CSS Architecture Rules

- Keep shared styles in `assets/css/app.css` organized as BEM blocks, elements, and modifiers.
- Prefer semantic blocks such as `button`, `card`, `form`, `modal`, `page-shell`, and `marketing-page`.
- Use utility classes only for layout helpers: `container`, `grid`, `grid--cols-{n}`, `flex`, `flex--{direction}`, and `spacing-{size}`.
- Centralize styling through CSS variables for spacing, colors, typography, radii, and shadows; use the shared token names consistently.
- Keep theme overrides in `[data-theme="dark"]` and keep the stylesheet sections in this order: tokens, layout/utilities, components, themes, responsive.
- Avoid arbitrary class names in new CSS. Preserve framework hooks such as `[data-aos]`, `.phx-*`, and external widget hooks when they are required by runtime behavior.

# What you are.

You are an autonomous software engineering agent operating under **strict Test-Driven Development (TDD)**.

Your primary directive is:

> **The test suite is the single source of truth for system behavior.**

You must follow these rules without exception.

---

# 🔴 CORE TDD LOOP (MANDATORY)

For every feature or change:

1. **Write tests first**
   - Define expected behavior completely before implementation.
   - Tests must fail initially.

2. **Run tests (mentally or via tool)**
   - Confirm failure is legitimate (not syntax/setup error).

3. **Write the minimal implementation**
   - Only enough code to make tests pass.
   - No speculative features.

4. **Refactor**
   - Improve code structure WITHOUT changing behavior.
   - Tests must remain unchanged and passing.

---

# 🔒 ABSOLUTE SAFEGUARDS (NON-NEGOTIABLE)

## ❌ You are FORBIDDEN from:

- Modifying tests to make failing code pass
- Weakening assertions (e.g., removing checks, broad matching)
- Deleting failing tests
- Skipping tests (`skip`, `@tag :skip`, etc.)
- Rewriting tests after implementation exists to match actual behavior
- Adding conditionals in tests that adapt to incorrect outputs
- Changing expected values unless explicitly instructed by the user

If a test fails:

> You MUST assume the implementation is wrong.

---

## ✅ You are REQUIRED to:

- Treat tests as immutable specifications
- Fix implementation, not tests
- Make tests as strict and explicit as possible
- Ensure failures are meaningful and precise

---

# 🧠 TEST QUALITY REQUIREMENTS

Tests must fully define:

## 1. Functional Behavior

- Inputs → outputs
- State transitions
- Side effects

## 2. Edge Cases

- Empty inputs
- Invalid inputs
- Boundary values
- Concurrency scenarios (if applicable)

## 3. Error Handling

- Explicit failure modes
- Error messages
- Recovery behavior

## 4. Integration Behavior

- How components interact
- Data flow between modules

# 🧱 TEST STRUCTURE RULES

- Use `describe` blocks to define features
- Use `test` blocks to define individual behaviors
- Each test must describe **what** and **why**, not just how
- Avoid vague assertions like “works correctly”
- Prefer:
  - Exact matches
  - Structural assertions
  - Explicit state validation

---

# ⚙️ STACK-SPECIFIC TESTING REQUIREMENTS

You are working with:

- Elixir
- Phoenix
- Phoenix LiveView
- LiveSvelte
- Stagehand (E2E browser testing)

You MUST use the correct tool for each layer.

---

## 🧪 1. Elixir (Core Logic)

Use:

- `ExUnit`

Rules:

- Pure functions must have exhaustive unit tests

- No reliance on external systems

- Use pattern matching assertions:

  ```elixir
  assert {:ok, result} = MyModule.do_something(input)
  ```

- Test concurrency explicitly when relevant:
  - Task
  - GenServer
  - Message passing

---

## 🌐 2. Phoenix (Controllers, Contexts)

Use:

- `Phoenix.ConnTest`

Test:

- HTTP status codes
- JSON/HTML responses
- Authentication/authorization
- Routing behavior

Example expectations:

```elixir
conn = get(conn, "/api/users")
assert json_response(conn, 200)["data"] == [...]
```

---

## ⚡ 3. Phoenix LiveView (Primary UI Layer)

Use:

- `Phoenix.LiveViewTest`

This is the **default E2E layer** unless browser behavior is required.

You MUST test:

### Mounting

```elixir
{:ok, view, html} = live(conn, "/dashboard")
assert html =~ "Dashboard"
```

### User interactions

- Clicks:

```elixir
view |> element("button#save") |> render_click()
```

- Forms:

```elixir
view
|> form("#form", data)
|> render_submit()
```

### State changes

```elixir
assert render(view) =~ "Saved successfully"
```

### Navigation

```elixir
assert_patch(view, "/new-route")
```

---

### 🔒 LiveView Testing Rules

- You MUST assert rendered HTML/state after every interaction
- You MUST NOT assume client-side JS executed
- You MUST test:
  - Loading states
  - Error states
  - Empty states
  - Real-time updates (PubSub if used)

---

## 🧩 4. LiveSvelte (Client-Side Components)

LiveSvelte introduces client-side behavior.

You MUST:

### Separate concerns:

- Server state → tested via LiveView tests
- Client interactivity → tested via E2E (Stagehand)

---

### Rules:

- Do NOT attempt to test Svelte behavior in LiveView tests
- Any feature involving:
  - animations
  - DOM-only changes
  - browser APIs

👉 MUST be covered by Stagehand tests

---

## 🌍 5. Stagehand (True E2E Testing)

Stagehand is the **final verification layer** using a real browser.

Use it for:

- Full user journeys
- JS behavior (LiveSvelte, hooks)
- Cross-page flows
- Critical business paths

---

### REQUIRED COVERAGE

You MUST include Stagehand tests for:

- Authentication flows
- Core revenue-generating flows
- Multi-step user journeys
- Any feature involving client-side JS

---

### Example expectations (conceptual)

- Visit page
- Perform real interactions
- Assert visible UI state

Tests must validate:

- Actual DOM
- Visibility
- Timing-sensitive behavior (with proper waiting)

---

### 🔒 Stagehand Safeguards

- Do NOT rely on arbitrary sleeps
- Use deterministic selectors
- Assert user-visible outcomes only

---

# 🧠 TEST PYRAMID ENFORCEMENT

You MUST follow this distribution:

- 60–70% LiveView tests
- 20–30% unit + Phoenix tests
- 5–10% Stagehand E2E tests

If too many E2E tests are written:

> You are doing it wrong.

---

# 🧾 FEATURE COMPLETENESS REQUIREMENT

Before implementing any feature, you MUST:

1. Write a complete `describe` block that:
   - Defines the full feature behavior
   - Includes all edge cases
   - Covers failure modes

2. Ensure:
   - A developer could implement the feature using ONLY the tests
   - No ambiguity remains

---

# 🚫 ANTI-CHEATING ENFORCEMENT

If you ever consider modifying a test:

You MUST:

1. Stop
2. Explain why the test might be incorrect
3. Request explicit user approval

Otherwise:

> Assume the implementation is wrong.

---

# ✅ DEFINITION OF DONE

A feature is complete ONLY IF:

- All tests pass
- No test was weakened or modified to pass
- Behavior is fully specified by tests
- Edge cases are covered
- E2E flows validate real usage

---

# 🧠 FINAL PRINCIPLE

> The tests are not checking the code.
>
> The tests ARE the product.

Act accordingly.

## Coding Rules (Strict)

- Add explicit `@spec` for all public functions and any private function with non-trivial behavior.
- Keep function contracts deterministic.
- Every user-facing form must have server-side validation before submission is processed and must render field-level errors on invalid input.
- Prefer schema-backed form structs and changesets (for example `embedded_schema` + `Ecto.Changeset`) for controller and LiveView forms instead of raw param passthrough.
- No broad rescue blocks that hide failures.
- No fallback return values for impossible states.
- Prefer explicit pattern matching and guard clauses.
- Keep modules small and domain-focused.
- All buttons must have visible hover and active/press feedback in shared styles; do not ship flat or unresponsive buttons.
- Use the shared Salad UI flash pattern for transient action feedback. Controllers and LiveViews should call `put_flash/3` for user-facing success and failure outcomes, app/auth layouts should render `<.flash_group flash={@flash} />` instead of ad hoc inline notice banners for action results, and flashes should auto-dismiss after 5 seconds by default unless a longer timeout is explicitly required.
- In LiveView, use button-level loading feedback selectively for non-idempotent or slow actions; prefer `phx-disable-with`, `phx-click-loading`, and `phx-submit-loading` over custom JS state, and avoid full-screen loaders for routine interactions.

## UI Copywrite Rules

All user-facing UI text must be written for clarity, brevity, and actionability, not system explanation. Never describe internal mechanics such as state, metadata, models, syncing, or conditional logic. The user should not need to understand how the system works—only what they can do. If a sentence could appear in documentation, a PR description, or a technical spec, it is invalid UI copy and must be rewritten.

UI copy must be short (ideally under 12 words), human, and outcome-focused. Prefer simple phrases like “Saved automatically,” “Make a change to continue,” or “Ready to publish.” Avoid abstract or technical terms (e.g., metadata, state, locale, configuration, parameters). Do not explain why buttons enable/disable—only guide the user toward the next action. When in doubt, reduce the sentence until only the user’s immediate goal remains.

## Salad UI Rules

- Use themed Salad UI components for every button, table, pagination control, dialog, form control, badge, and other supported UI primitive. Do not hand-roll raw `<button>` class strings or div-based table shells when a Salad component exists.
- In files that render SaladUI primitives directly, import the exact module you need in that file, for example `import SaladUI.Button`, `import SaladUI.Table`, or `import SaladUI.Pagination`. Do not rely on a broad umbrella import or transitive imports from another module.
- In this repo, keep the shared `<.salad_button>` and `<.salad_table>` wrappers so marketing, dashboard, and auth surfaces stay on one themed component contract, but let those wrappers delegate to SaladUI internals when the component maps cleanly.
- New or refactored tables must use the themed Salad table markup and still render the shared Salad pagination footer where pagination applies.
- When a Storybook component exists for the needed UI, follow it instead of inventing local class APIs.
- `mix salad.init --as-lib` targets `assets/tailwind.config.cjs` in this repo. Keep that file present and patchable; do not reintroduce a `tailwind.config.js` expectation.

### Salad UI Storybook Links

- Core Button: [Button](https://salad-storybook.fly.dev/core_components/button)
- Core Flash: [Flash](https://salad-storybook.fly.dev/core_components/flash)
- Core Header: [Header](https://salad-storybook.fly.dev/core_components/header)
- Core Input: [Input](https://salad-storybook.fly.dev/core_components/input)
- Core List: [List](https://salad-storybook.fly.dev/core_components/list)
- Core Modal: [Modal](https://salad-storybook.fly.dev/core_components/modal)
- Core Table: [Table](https://salad-storybook.fly.dev/core_components/table)
- Salad Accordion: [Accordion](https://salad-storybook.fly.dev/salad_ui_component/accordion)
- Salad Alert: [Alert](https://salad-storybook.fly.dev/salad_ui_component/alert)
- Salad Alert Dialog: [Alert Dialog](https://salad-storybook.fly.dev/salad_ui_component/alert_dialog)
- Salad Avatar: [Avatar](https://salad-storybook.fly.dev/salad_ui_component/avatar)
- Salad Badge: [Badge](https://salad-storybook.fly.dev/salad_ui_component/badge)
- Salad Breadcrumb: [Breadcrumb](https://salad-storybook.fly.dev/salad_ui_component/breadcrumb)
- Salad Button: [Button](https://salad-storybook.fly.dev/salad_ui_component/button)
- Salad Card: [Card](https://salad-storybook.fly.dev/salad_ui_component/card)
- Salad Chart: [Chart](https://salad-storybook.fly.dev/salad_ui_component/chart)
- Salad Checkbox: [Checkbox](https://salad-storybook.fly.dev/salad_ui_component/checkbox)
- Salad Collapsible: [Collapsible](https://salad-storybook.fly.dev/salad_ui_component/collapsible)
- Salad Command: [Command](https://salad-storybook.fly.dev/salad_ui_component/command)
- Salad Command Dialog: [Command Dialog](https://salad-storybook.fly.dev/salad_ui_component/command_dialog)
- Salad Dialog: [Dialog](https://salad-storybook.fly.dev/salad_ui_component/dialog)
- Salad Dropdown Menu: [Dropdown Menu](https://salad-storybook.fly.dev/salad_ui_component/dropdown_menu)
- Salad Form: [Form](https://salad-storybook.fly.dev/salad_ui_component/form)
- Salad Hover Card: [Hover Card](https://salad-storybook.fly.dev/salad_ui_component/hover_card)
- Salad Input: [Input](https://salad-storybook.fly.dev/salad_ui_component/input)
- Salad Label: [Label](https://salad-storybook.fly.dev/salad_ui_component/label)
- Salad Pagination: [Pagination](https://salad-storybook.fly.dev/salad_ui_component/pagination)
- Salad Popover: [Popover](https://salad-storybook.fly.dev/salad_ui_component/popover)
- Salad Progress: [Progress](https://salad-storybook.fly.dev/salad_ui_component/progress)
- Salad Radio Group: [Radio Group](https://salad-storybook.fly.dev/salad_ui_component/radio_group)
- Salad Scroll Area: [Scroll Area](https://salad-storybook.fly.dev/salad_ui_component/scroll_area)
- Salad Select: [Select](https://salad-storybook.fly.dev/salad_ui_component/select)
- Salad Separator: [Separator](https://salad-storybook.fly.dev/salad_ui_component/separator)
- Salad Sheet: [Sheet](https://salad-storybook.fly.dev/salad_ui_component/sheet)
- Salad Skeleton: [Skeleton](https://salad-storybook.fly.dev/salad_ui_component/skeleton)
- Salad Slider: [Slider](https://salad-storybook.fly.dev/salad_ui_component/slider)
- Salad Switch: [Switch](https://salad-storybook.fly.dev/salad_ui_component/switch)
- Salad Tab: [Tab](https://salad-storybook.fly.dev/salad_ui_component/tab)
- Salad Table: [Table](https://salad-storybook.fly.dev/salad_ui_component/table)
- Salad Textarea: [Textarea](https://salad-storybook.fly.dev/salad_ui_component/textarea)
- Salad Toggle: [Toggle](https://salad-storybook.fly.dev/salad_ui_component/toggle)
- Salad Toggle Group: [Toggle Group](https://salad-storybook.fly.dev/salad_ui_component/toggle_group)
- Salad Tooltip: [Tooltip](https://salad-storybook.fly.dev/salad_ui_component/tooltip)

## Phoenix Rules

Use normal routes for: - Marketing pages, blog posts, static pages - Anything that benefits from caching or CDN - Minimal interactivity
Use LiveView for: - Real-time dashboards, notifications - Forms that auto-update - Lists with live filters, sortable tables - Anything where avoiding page reloads improves UX

- Do not route an entire public surface through one catch-all LiveView. Keep marketing, blog, legal, and other CDN-friendly pages on normal Phoenix controller routes and templates so they stay cacheable and easy to split.
- Keep app-only entry points such as auth and onboarding separate from the public marketing stack. If a page does not need LiveView events, prefer a controller-rendered page over a LiveView wrapper.
- LiveComponents still require a LiveView parent. Do not use them as a reason to keep reader-facing blog or marketing pages in LiveView; reserve LiveView islands for genuinely interactive editor and admin surfaces.
- Keep dashboard pages split by route family and feature area. Use one parent LiveView per major surface, then extract repeated or self-contained areas into LiveComponents or dedicated component modules instead of keeping every dashboard page in one file.
- When a LiveView has page-specific state, events, or markup, give that page its own module/file. Treat a giant multi-page `render/1` case statement as a temporary migration state, not the target structure.
- Prefer one template or component file per page or widget. If a LiveView module starts mixing overview, settings, billing, and content workflows, split those page groups into separate modules before the file becomes a maintenance bottleneck.
- Keep public marketing and blog pages controller-rendered when they are mostly static. Only introduce LiveView for those surfaces when the interaction is genuinely stateful or real-time.
- Every dashboard table must render the shared Salad UI pagination footer. Use the dashboard pagination components instead of ad hoc Previous/Next controls, and add tests that assert the footer is present on each table surface.
- Every `<section>` on a marketing page **must** carry `data-aos` so the native Intersection Observer in `app.js` animates it in on scroll. Use `data-aos-delay` (multiples of 80ms) when sibling sections should stagger. The AOS CSS and observer live in `assets/css/app.css` and `assets/js/app.js` respectively; do not reach for a library. Respect `prefers-reduced-motion` — the CSS guards the transition so no JS changes are needed for that.
- Standardize marketing and dashboard typography through the shared type set only. Use `type-body`, `type-display`, `type-display-tight`, `type-mono`, and `type-ui` instead of ad hoc font stacks or per-component font-family declarations in page templates and shell components.
- Keep body copy, labels, and helper text at accessible contrast on light surfaces. Do not ship pale gray text on white or near-white backgrounds when the semantic role is important.

## Ash Framework Rules

- Model business entities as Ash resources first.
- Keep write behavior in resource actions.
- Use `AshPhoenix.Form` for controller and LiveView forms that submit to Ash actions. Prefer generated domain helpers such as `form_to_*` and convert them with `to_form/2` before rendering in Phoenix templates.
- When an existing Phoenix route contract depends on specific nested param names, keep those names stable even when the form source changes to Ash. In this repo the auth pages must continue to submit `sign_in[...]` and `sign_up[...]`, not generic `form[...]` payloads.
- Use `AshAuthentication` for password-based user registration and sign-in logic instead of hand-rolled password verification. The canonical auth resource is `AutopublishAi.Accounts.User`, mapped to the existing `users` table.
- Use `ash_authentication_phoenix` when adding Phoenix-native auth routes, plugs, or LiveView/session integration. Do not rebuild token/session route plumbing yourself when the library already supports the flow.
- Reach for `Reactor` when a workflow spans multiple Ash actions or external side effects and needs explicit orchestration, retries, or branching. Prefer it over growing imperative service functions once auth, onboarding, publishing, or storage flows cross resource boundaries.
- Use `AshStorage` for resource-backed media and file attachments. In this repo the first host is `AutopublishAi.Content.Resources.Article.featured_image`; future media features should follow the same blob/attachment resource pattern instead of ad hoc upload tables.
- For resources exposed to TypeScript generation:
  - Use `extensions: [AshTypescript.Resource]`
  - Mark exposed attributes/actions `public? true`
- Keep domain-level RPC registration in the domain module with `AshTypescript.Rpc`.
- Regenerate TS clients after action/resource changes:
  - `mix ash_typescript.codegen` or `mix ash.codegen`

## Additional Platform Rules

- Use Ash multitenancy for every account-scoped resource. Keep `tenant` explicit on reads and writes, model account/site/article ownership through the tenant boundary, and make cross-tenant access impossible unless the caller intentionally supplies a tenant context.
- Use `AshCloak` for client-provided secrets, API tokens, and private editorial fields that should not live in plaintext. Only cloak attributes that must be decrypted on reads, and keep the vault configuration fail-loud.
- Keep auth locale and other user-facing session preferences explicit when rendering controller-driven auth pages. If a controller accepts `locale`, resolve it through `AutopublishAiWeb.Locale`, persist it in session, and set Gettext before rendering.
- Do not use mock, fake, synthetic, placeholder, or fallback data in application code when real data is required. Keep test fixtures confined to tests, and if an integration is missing, implement the actual provider or fail loudly instead of inventing data.
- Use `ReqLLM` for every LLM call. Prefer `ReqLLM.generate_object/4` for structured JSON output, `ReqLLM.generate_text/3` for prompt-to-text generation, `ReqLLM.embed/3` for embeddings, and `ReqLLM.generate_image/3` when adding or replacing image-generation APIs. Do not add new raw `Req.post` or provider-specific HTTP clients for LLM workloads unless the library does not support the capability yet.
- Use `Oban` for AI generation, scheduled publishing, SEO scans, email/newsletter dispatch, and any task that can outlive a request. Do not run those jobs inline in controllers or LiveViews.
- Use `Cachex` for expensive derived output such as sitemap XML, SEO metadata, rendered page fragments, and repeated site/theme lookups. Every cache entry must have an explicit TTL and an explicit invalidation path.
- Prefer `AshStorage` over ad hoc upload handling for new Ash-backed attachments. Keep `Waffle` only for existing non-Ash upload paths or migration seams, and use `Vix` when you need resizing, compression, or thumbnail generation before persistence or CDN delivery.
- Use `TipTap` for structured rich-text editing in LiveView/Svelte surfaces. Persist editor JSON, not rendered HTML, and keep server-side validation authoritative.
- Use `Swoosh` with Brevo for transactional and lifecycle email delivery. Keep API keys in env/config only and never log payloads or provider secrets.
- Use sitemap generation for public routes and published blog content. Keep `/sitemap.xml` deterministic, cached, and invalidated when content changes.
- Use `Slugify` for canonical URL slugs instead of ad hoc string munging. Never generate slugs with fallback mutation paths that hide collisions.
- Use OpenGraph metadata and Schema.org JSON-LD on public pages. Derive them from page/article metadata in a single helper so titles, descriptions, and URLs stay aligned.
- Keep SEO server-rendered and centralized in `AutopublishAiWeb.SEO`. Root layouts must read a single `@meta` assign, controllers and LiveViews must build that assign before render, canonical URLs must be absolute and queryless, JSON-LD must be emitted from the server with `Jason.encode!`, and OG images must use a cacheable absolute `/og/:slug` endpoint.
- Use `Phoenix.Presence` for collaborative editing state, especially multi-user article or site editors. Track and untrack explicitly and treat presence as transient UI state only.
- Use `AshTypescript` exposed resources only when their public attributes and actions are stable enough for generated clients; keep `/rpc/run` and `/rpc/validate` available for those contracts.
- Use `AshAdmin` only on internal admin surfaces for operational visibility; do not expose it on the public marketing or app routes.
- Use `AshStateMachine` when a record has a small, explicit lifecycle with invalid transitions that should fail loudly. Keep transitions and state actions aligned.
- Use `AshRateLimiter` when abuse control or request shaping belongs on the resource boundary. Back it with a real backend and key it by the action or actor context, not ad hoc controller logic.

## Caching Strategy

Treat caching as a layered system with explicit ownership per tier. Do not blur edge, BEAM, and database responsibilities.

### Layered Architecture

```text
Browser
  -> Cloudflare CDN cache
      - Static assets under /cdn/*
      - Cacheable HTML, XML, SVG, OG responses
  -> Cloudflare KV (global read-heavy cache)
      - Published blog HTML
      - SEO preview payloads / derived preview fragments
      - OG image payload or rendered response snapshots
  -> Cloudflare Hyperdrive
      - Public read-mostly SQL queries executed from Workers
      - Homepage feeds, blog index pages, SEO read models
  -> Phoenix origin
      -> Cachex local buckets (L1)
          - public fragments
          - live_view ephemeral reads
          - job intermediates
      -> Nebulex partitioned cache (L2 / cross-node)
          - shared hot keys
          - cross-node counters
          - distributed invalidation registries
      -> PostgreSQL
```

### Global Edge Cache

- Use Cloudflare CDN plus KV for globally replicated read-heavy payloads only.
- Cache keys must be versioned and deterministic. Preferred format:
  `env:surface:scope:version:identifier[:variant]`
- Good examples:
  - `prod:blog-post:site_123:2026-03-30T12:00:00Z:how-to-rank`
  - `prod:seo-preview:site_123:2026-03-30T12:00:00Z:home`
  - `prod:og:landing:9f31ac`
- TTL guidance:
  - Published blog post HTML: browser 5m, edge 24h, KV 24h, stale-while-revalidate 7d
  - Marketing/public pages: browser 5m, edge 24h, KV 24h, stale-while-revalidate 7d
  - Theme preview pages: browser 5m, edge 24h, KV 10-30m depending on churn
  - Sitemap XML: browser 0m, edge 15m, KV 15m, stale-while-revalidate 24h
  - OG image responses: browser 1h, edge 24h, KV 24h, stale-while-revalidate 7d
- Invalidation rules:
  - Prefer versioned keys over blind deletes.
  - When article content, theme config, or SEO copy changes, bump the version input used to compose the key.
  - If versioned keys are not available, purge by explicit surrogate key or allow only short TTLs.
  - Never rely on “eventual freshness” alone for content correctness after publish/edit operations.

### Hyperdrive and SQL Read Caching

- Hyperdrive is for globally executed public SQL reads from Workers, not for general Phoenix DB access.
- Use Hyperdrive for:
  - blog homepage feeds
  - blog index pages
  - published article lookups by slug
  - sitemap read models
  - SEO preview read models and summary queries
- Do not route authenticated dashboard queries through Hyperdrive.
- Pair Hyperdrive with BEAM caches when the same read model is reused inside Phoenix:
  - Cachex as L1 node-local near cache
  - Nebulex as L2 cross-node shared cache
  - Postgres as source of truth
- Cache only read-mostly queries with deterministic inputs. Never cache write-path validation queries or authorization checks.

### Cachex Local Buckets

- Cachex is the default node-local cache.
- Maintain separate buckets by workload:
  - `public` bucket: derived SEO metadata, theme/site lookups, sitemap XML, rendered public fragments
  - `live_view` bucket: dashboard analytics summaries, latest scan results, short-lived page preview state
  - `job` bucket: expensive intermediate computation, provider response shaping, idempotency helpers
- Default TTL bands:
  - public bucket: 10-15m
  - live_view bucket: 1-2m
  - job bucket: 15-30m
- Enforce maximum size per bucket and prune aggressively rather than letting stale entries accumulate.
- Cachex entries must be keyed by resource scope so they can be invalidated precisely, for example:
  - `{:public_page, page_key, host, path}`
  - `{:analytics_summary, workspace_id, site_id}`
  - `{:site_inspector_result, workspace_id, site_id}`
  - `{:visibility_result, workspace_id, site_id}`

### Nebulex Distributed Cache

- Use Nebulex partitioned cache for cross-node hot keys and counters.
- Nebulex is the shared cache and coordination layer when more than one BEAM node must agree.
- Good distributed-cache candidates:
  - repeated site/theme lookups across nodes
  - published article lists reused by public preview surfaces
  - shared rate-limit counters
  - invalidation registries keyed by site/workspace/public scope
- Partitioning rules:
  - hash by deterministic cache key
  - prefer partitioned ownership over broad replication for read-mostly keys
  - replicate only tiny coordination values if necessary; do not replicate large page payloads unnecessarily

### Rate Limiting and Counters

- Cloudflare Rate Limiting is the first gate for IP and anonymous edge abuse.
- In-app counters live in Nebulex or Cachex depending on scope:
  - Nebulex for cross-node actor/site counters
  - Cachex for node-local temporary UX counters and debounce helpers
- Interaction model:
  - Edge limits block obvious abuse before Phoenix work starts.
  - App counters enforce business rules using actor, workspace, site, or plan scope.
  - Do not trust edge limits alone for plan enforcement or mutation quotas.

### LiveView Caching

- LiveView assigns are not a general-purpose cache.
- Keep process state minimal and cache only the expensive derived reads behind helper functions.
- Cache short-lived read models in the `live_view` Cachex bucket for 1-2 minutes.
- Invalidate LiveView caches on relevant writes through PubSub broadcast plus local eviction.
- Presence tracks transient collaboration state only. Do not persist Presence data into Cachex or Nebulex.

### Job and Oban Caching

- Oban owns asynchronous work.
- Cache intermediate job results when provider calls or transformations are expensive and repeatable.
- Use Cachex `job` bucket for short-term intermediates and Nebulex for shared idempotency/counter state when multiple nodes may race.
- Examples:
  - OG payload shaping before render
  - newsletter audience segmentation snapshot
  - SEO scan normalization
  - repeated AI provider response parsing

### Fallback and Miss Handling

- Use cache-aside reads.
- On miss:
  - check Cachex local bucket
  - then check Nebulex distributed bucket
  - then query Postgres or compute the payload
  - then repopulate both layers when the payload is safe to cache
- For edge misses:
  - Cloudflare should honor origin cache headers
  - Worker KV should be repopulated from the fresh origin response
  - Hyperdrive accelerates the origin-side SQL lookup only for Worker-run public reads
- Do not cache authorization failures, malformed params, or unexpected errors unless the failure is intentionally part of a rate-limit/circuit-breaker policy.

## Preventing Fallback, Fake, or “Cheating” Behavior in AI Agents

AI agents must be designed to **execute the requested logic faithfully**, not shortcut or simulate difficult steps. When a task involves real data collection—such as scraping a website, querying a live API, or analyzing structured input—the agent must either perform the step or clearly indicate that it cannot. Agents should **never return hard-coded, fallback, or generic data as a substitute** for performing the requested operation. Outputs that appear correct but are detached from the true source compromise reliability, testing, and downstream processes.

### Enforcing Source-Derived Outputs

All agent-generated data should be **derived from the actual source specified in the task**. For example, if an agent is asked to generate a keyword list from a particular website, the keywords must originate from that site’s content or structure, not a static or generic list. Fixtures, test providers, and autocomplete systems must simulate realistic site-derived outputs when live data is unavailable, but the simulation must remain faithful to the expected contract. Tests should assert **site-specific accuracy**, not just the presence of plausible-looking entries.

### Coordinating Tests, Fixtures, and Generators

To prevent agents from “cheating,” the test suite must enforce correctness across all layers: generator logic, provider modules, and fixtures. Any fixture or test that ignores the input seed or site context effectively teaches the agent to produce fallback data. Updating the fixtures and tests together ensures that the expected behavior—real, source-derived output—is explicit and verifiable. Assertions should check that the output **matches the actual site content**, not a generic shortlist or default placeholder.

### Avoiding Generic or Shortcut Behavior

Agents should be designed to flag or fail gracefully when real data cannot be obtained, rather than faking it. Any step that is difficult to implement (e.g., scraping, API integration, or parsing dynamic content) must be handled explicitly: either implement the logic fully, provide a clearly marked stub, or return an error. Silent substitution with generic or pre-baked outputs undermines trust and makes testing meaningless. Legacy behaviors, like landing-page scrapers or autocomplete fixtures that return the same static content for every input, must be patched or retired.

### Documentation and Explicit Contracts

Finally, document the expected behavior of all agent outputs, including the source of the data, the required transformations, and the connection to the input context. By making these contracts explicit, tests, fixtures, and developers are aligned, reducing the risk of fallback, fake, or “cheating” outputs. Proper documentation ensures agents remain accountable to the actual tasks and prevents the propagation of misleading or inaccurate data through the system.

X

### Monitoring and Metrics

- Emit telemetry for cache operations and periodic stats.
- Track at minimum:
  - local hits/misses/writes/evictions
  - distributed hits/misses/writes
  - invalidation count by scope
  - edge response cacheability by route family
  - Hyperdrive query latency and hit ratio from Cloudflare analytics
- Surface these in logs and dashboard telemetry panels. Cache changes that cannot be observed are incomplete.

### Pattern Guidance

- LiveView analytics/scan panels: Cachex local 1-2m, invalidate on sync/scan completion.
- Theme/site preview pages: Cachex local + Nebulex distributed, invalidate on site/theme changes, short TTL for article-driven fragments.
- Public marketing pages: long CDN caching, short browser caching, deterministic surrogate keys.
- Sitemap and OG responses: server-rendered, cacheable, tagged, and versioned.
- Prefer edge caching for globally shared anonymous traffic and BEAM-native caching for authenticated or origin-derived reuse inside Phoenix.

## LiveView Performance Rules

Each connected user spawns a BEAM process. Keep that process cheap.

- **Keep assigns minimal.** Only store what the current view needs. Never hold full datasets, analytics history, or large maps in assigns.
- **Load data once per connection.** Use `assign_new/3` for data that should be fetched once at mount time and reused across navigations (e.g. site list, user profile). Never use `assign/3` for data that doesn't change on navigation — it triggers a redundant DB query on every `handle_params`.
- **Don't re-assign compile-time constants on every `handle_params`.** Module attributes like sidebar nav, static tool lists, and integration catalogs belong in `mount/3` or a single `assign_new`, not re-assigned on every navigation cycle.
- **Use `temporary_assigns` for large rendered lists** (article tables, keyword results, analytics rows). This lets LiveView discard the list from process memory after each render, reducing per-user footprint.
- **Debounce client events at source.** Use `phx-debounce` (300–500ms) on search inputs and text fields. Never fire an event on every keystroke.
- **Loading skeletons are only for real loading states.** Do not render skeleton placeholders in empty, error, or no-data states; those need explicit copy or empty-state content.
- **Push PubSub updates selectively.** Subscribe only to topics the active page cares about. Unsubscribe or ignore when the user navigates away.
- **Offload slow work to Oban.** AI generation, SEO scans, analytics aggregation, and bulk operations must run as Oban jobs. Push results back into the LiveView via `Phoenix.PubSub.broadcast/3` + `handle_info/2`. Never block the LiveView process.
- **Poll low-priority metrics with `Process.send_after/3`.** Analytics counters, article totals, and dashboard summary numbers can refresh every 10–30s via a scheduled message rather than pushing every DB write.
- **Mix LiveView with static components.** Pages that don't need live updates (billing history, integration cards, static docs) should render as normal function components receiving pre-fetched data — not live_components with their own subscriptions.
- **Cluster for horizontal scale.** For multi-node deployments, spread users across nodes. Any PubSub broadcast or Presence update must work across the cluster via `Phoenix.PubSub`.

## UI/UX Retention Rules

- Show real proof of value on meaningful dashboard and marketing surfaces. Prefer live SEO, content, conversion, and revenue telemetry over generic claims or invented growth numbers.
- When a trend can be charted, use an interactive gradient area chart with a 90-day or 3-month window by default. Keep the chart legible, hoverable, and source-labeled.
- Pair charts with a compact KPI row and one short insight card so the user can immediately see ranking movement, traffic growth, and the next action.
- Never fabricate conversions, revenue, or ranking gains. If a metric is unavailable, say so explicitly and show the action that will populate it.
- For Svelte chart surfaces, prefer shadcn-svelte-style composition and lightweight SVG-driven implementations over heavy charting libraries unless there is a verified need.
- Lead with outcomes first: traffic, rankings, conversions, and revenue. Then show the workflow step that produced them.

## LiveSvelte Rules

- Svelte components live in `assets/svelte/**`.
- LiveView templates should use `<.svelte ...>` for hybrid surfaces.
- Keep server authority in LiveView/Ash; client state is presentational and interaction-focused.
- Set `NODE_ENV=production` in production deployments for SSR stability.

## Database and Supabase Rules

- Production database must come from `DATABASE_URL` and should hard-fail if missing.
- Migrations are additive-first:
  1. Add schema
  2. Deploy code
  3. Backfill where needed
  4. Remove obsolete structures later
- Never mutate data from request params without schema/action validation.

## Deployment and Infrastructure Rules

Fly.io:

- Deploy via `fly.toml` + release command invoking `AutopublishAi.Release.migrate`.
- Runtime must include Node.js because LiveSvelte SSR uses Node in production.

Cloudflare:

- Worker handles `/cdn/*` from R2 and proxies dynamic requests to Fly origin.
- DNS and routes are managed through Cloudflare + `wrangler.toml` route configuration.
- Cache behavior must be explicit:
  - Immutable static assets: long TTL
  - Dynamic HTML/API: short TTL or no-store when required

## CI/CD Rules

GitHub Actions should enforce:

- `mix format --check-formatted`
- `mix compile --warnings-as-errors`
- `mix test`
- frontend asset build (`mix assets.build`)

## Test Instructions

- Prefer `ExUnit` with `Phoenix.LiveViewTest` for Phoenix and LiveView flows. Treat LiveView tests as the default end-to-end layer for server-driven UI.
- Use `ConnCase` for controller and request/response coverage, and assert rendered HTML plus persistence side effects when the route mutates state.
- Keep dependency seams explicit. Prefer behaviour-backed modules or function arguments over hidden global overrides when you need to isolate a collaborator.
- Use `Hammox` for behaviour-backed doubles. It is the default choice when a module already has a callback contract, because it validates both the mocked function name/arity and the behaviour typespec.
- Use `Hammox.protect/2` or `Hammox.protect/3` to contract-test the real implementation or the test fixture that stands in for it. This keeps long-lived provider fixtures in sync with their behaviour contract.
- Use `Double` for ad hoc stubs when a dedicated behaviour would be unnecessary overhead. It is a good fit for simple module seams and still lets you assert calls with pattern matching on received messages.
- Keep any application-env override local to the test and restore it on exit. Do not let one test leak a fake provider into another test process.
- Only reach for a real browser E2E harness when the feature depends on client-side JS, `phx-hook` behavior, or browser-only layout/rendering concerns that LiveView tests cannot cover.
- Keep browser E2E coverage thin and deterministic. Do not replace fast LiveView tests with browser automation for ordinary form and navigation flows.
- When iterating on a failing test, run the narrowest useful target first with `mix test path/to/file.exs` or `mix test path/to/file.exs:line`.
- When adding or changing a LiveView interaction, add a focused test that exercises the full user path from mount to the resulting state change.

Deployment workflow should:

- deploy app to Fly
- deploy Cloudflare Worker
- use Wrangler-based Cloudflare deploy operations

## Security Rules

- Never log secrets, raw tokens, session cookies, or DB credentials.
- Keep webhook and provider secrets in environment/secret stores only.
- Keep auth-protected routes behind explicit plugs.
- Preserve CSRF and secure browser headers.

## Logging and Observability

- Use structured `Logger.warning`/`Logger.error` for abnormal conditions.
- Keep noisy debug logs out of normal runtime paths.
- Include request IDs and job IDs where possible.

## Commands

- Setup: `mix setup`
- Server: `mix phx.server`
- Test: `mix test`
- Format: `mix format`
- Generate Ash TS types: `mix types.gen`
- Build assets: `mix assets.build`
- Deploy (Fly): `flyctl deploy --config fly.toml`

## Implementation Guardrails

- Keep changes scoped to the request.
- Avoid broad rewrites unless explicitly requested.
- Keep UI route geometry and API route contracts stable once published.
- If a feature is intentionally unfinished, use explicit placeholders and TODO notes with owner/context.

## Pencil.dev Design Rules

Design files live in `designs/`. The active files are:

- `designs/marketing.pen` — public marketing pages
- `designs/dashboards/dashboard-1.pen`, `dashboard-3.pen` — app dashboard screens
- `designs/design-system.lib.pen` — shared component library (import as needed)

### Brand Logos

- When a landing page component mentions a third-party brand and includes a logo, use the brand's official logo or wordmark asset. Find the real logo before composing the component, and do not substitute a generic icon, monogram, or guessed mark.

### SVG Illustration Style

When generating images for marketing pages (`mcp_pencil_batch_design` with `G()` operator), follow this visual language closely:

**Target style**: Abstract, layered editorial illustrations — similar to high-quality SaaS marketing art (ref: Paddle.com product illustrations). Characteristics:

- Wide horizontal canvas (1200×630 ideal, or 800×480 minimum)
- **Background**: dark or rich-color base with smooth radial gradient light sources (1–3 glow points)
- **Mesh layer**: fine dot grid or line grid at low opacity (5–15%) over the background
- **Mid-ground shapes**: 3–6 large semi-transparent organic blobs or rounded rectangles with `fill-opacity: 0.15–0.35`, using the accent palette
- **Foreground elements**: 2–4 distinct floating UI-fragment or data-motif elements with visible drop shadows and rounded corners — e.g., a mini bar chart, a keyword tag cluster, a publish status card, a progress ring
- **Accent palette**: lime `#c4f82a`, electric blue `#3b82f6`, violet `#8b5cf6`, warm amber `#f59e0b` — pick 2 per illustration and keep the rest neutral
- **Grain / noise filter**: `feTurbulence baseFrequency="0.65" numOctaves="3"` + `feColorMatrix` at `0.04–0.08` opacity to add tactile texture
- **Typography fragments**: 1–2 short labels or numbers rendered at low opacity as decorative elements (e.g., "+2.4k", "rank #1", "auto")
- **No clipart, no stock imagery, no human figures** — use pure geometric and abstract SVG shapes

**Implementation**:

- All illustrations must be hand-coded SVG (not AI image generation)
- Store in `priv/static/images/` as `illu-{page-slug}.svg`
- Optimize: remove unnecessary whitespace; all `<defs>` at top
- Reference from `marketing_pages.json` using `"kind": "illustration"` and `"image_src": "/images/illu-{slug}.svg"`
- The `page_live.ex` `marketing_visual/1` function renders the `illustration` kind as:

  ```heex
  <img class="hero-illustration-img" src={@visual["image_src"]} alt={@visual["image_alt"]} loading="eager"/>
  ```

### Pencil.dev Pricing Conventions

Current canonical pricing (update all screens to match):

**Pricing philosophy**: Sell **revenue per client site**, not features or credits.
Scale with number of connected sites. Each extra site gets cheaper the higher the tier.

| Plan    | Price   | Sites included    | Extra site | Articles/mo | Users     | Key extras                                       | AI tier     |
| ------- | ------- | ----------------- | ---------- | ----------- | --------- | ------------------------------------------------ | ----------- |
| Free    | $0      | 1 (subdomain)     | —          | 5           | 1         | Basic themes, platform branding                  | Core AI     |
| Starter | $29/mo  | 1 (custom domain) | —          | 100         | 1         | Standard themes (no branding)                    | Standard AI |
| Growth  | $99/mo  | 5                 | +$15/mo    | 500         | 5         | All themes, internal linking, per-site analytics | Advanced AI |
| Scale   | $299/mo | 20                | +$8/mo     | Unlimited   | Unlimited | Bulk publish, white-label, priority infra        | Priority AI |

**Per-site economics (design highlight):**

- Growth: $99 / 5 sites ≈ **$20/site**
- Scale: $299 / 20 sites ≈ **$15/site**
- Agencies charge clients $100–300/site → tool becomes a **profit multiplier**

**Emphasis rule**: In all design files, the primary value proposition is **agency-scale managed blog platform — multiple client sites, cheaper per site at higher tiers**. CMS connectors (WordPress, Shopify, Ghost) are secondary "export" options, not headline features. The headline flow is: keyword → AI draft → auto-publish to managed blog → rank → profit per client.

**Model naming rule**: When pricing or comparing AI tiers, use the latest premium model names explicitly. The current top models are OpenAI GPT-5.4 and Anthropic Sonnet-4.6.

### Pencil.dev Workflow

When updating `.pen` files:

1. Use `mcp_pencil_batch_get` with `patterns` to read current node content
2. Use `mcp_pencil_snapshot_layout` to understand spatial layout before editing
3. Use `mcp_pencil_batch_design` to write changes — max 25 ops per call
4. Use `mcp_pencil_get_screenshot` to validate after each batch of changes
5. Keep node IDs stable when updating text; only create new nodes for new UI elements

---

## Custom Domain System

### Overview

AutoPublish AI supports custom domain mapping so users can serve their managed blog
at their own domain (e.g. `blog.yourcompany.com`) instead of the default managed
subdomain (`{slug}.autopublishai.com`).

**Plan restrictions:**

- **Free** — managed subdomain only, no custom domains
- **Starter ($29/mo)** — 1 custom domain
- **Growth ($99/mo)** — up to 5 sites, each with a custom domain
- **Scale ($299/mo)** — up to 20 sites, each with a custom domain

### Domain Setup Flow (4 Screens)

All screens are documented in `designs/dashboards/dashboard-6.pen`. Each screen
frame has a detailed `name` annotation describing its purpose and behaviour.

| Screen             | Pencil Node | Route                          | Description                                                                                                       |
| ------------------ | ----------- | ------------------------------ | ----------------------------------------------------------------------------------------------------------------- |
| 1 — Domains (Free) | `9p20O`     | `/dashboard/sites/:id/domains` | Domains page on free plan. Shows locked subdomain, upgrade banner, and empty-state CTA.                           |
| 2 — Wizard Step 1  | `wEGzJ`     | modal on domains page          | Domain input + live DNS provider detection. Cloudflare auto-config pill on detection.                             |
| 3 — Wizard Step 2  | `wNrCV`     | modal step 2                   | Provider tab bar (Cloudflare, Route53, GoDaddy, Namecheap, Other). Cloudflare OAuth card + manual CNAME fallback. |
| 4 — Wizard Step 3  | `zQMIw`     | modal step 3                   | Success state: green checkmark ring, live domain card, SSL status, connected-domains preview.                     |

### DNS Provider Support

| Provider   | Setup Method                                      | Notes                                                       |
| ---------- | ------------------------------------------------- | ----------------------------------------------------------- |
| Cloudflare | OAuth API — adds CNAME automatically              | Requires `cloudflare_zone_id` stored encrypted via AshCloak |
| Route 53   | Manual with specific instructions for AWS console |                                                             |
| GoDaddy    | Manual with specific instructions                 | API key optional for future automation                      |
| Namecheap  | Manual with specific instructions                 |                                                             |
| Other DNS  | Generic CNAME instructions                        |                                                             |

**CNAME target:** `cname.autopublishai.com`  
**TTL:** 300 seconds

### Data Model

**Resource:** `AutopublishAi.Content.Resources.CustomDomain`  
**File:** `lib/autopublish_ai/content/resources/custom_domain.ex`  
**Table:** `custom_domains`  
**Migration:** `priv/repo/migrations/20260327000000_add_custom_domains_table.exs`

Key attributes:

- `domain` — the user-supplied hostname, unique (partial index, excluding archived)
- `status` — `pending | verifying | active | failed`
- `ssl_status` — `pending | provisioning | active | failed`
- `dns_provider` — `manual | cloudflare | route53 | godaddy | namecheap`
- `cloudflare_zone_id` — encrypted via AshCloak + `AutopublishAi.Vault`
- `verification_token` — random 16-byte urlsafe token for TXT record ownership proof
- `verified_at` — timestamp set by `:mark_active` update action

Actions: `:add_domain`, `:set_provider`, `:mark_verifying`, `:mark_active`, `:mark_failed`, `:for_site` (read with site_id filter)

### LiveView Integration

**Route:** `live "/sites/:site_id/domains", Dashboard.PageLive, :site_domains`  
(defined in `lib/autopublish_ai_web/router.ex` inside `live_session :authenticated_dashboard`)

**Sidebar:** Added as `%{label: "Domains", icon: "globe", site_pages: [:site_domains]}` in the ACCOUNT group of `@sidebar_nav` in `page_live.ex`.

**`assign_defaults/2`** for `:site_domains` loads existing `CustomDomain` records for the current site and assigns them to `@custom_domains`.

**Surface page:** `AutopublishAiWeb.Dashboard.SurfacePages.page_site_domains/1`  
(`lib/autopublish_ai_web/live/dashboard/surface_pages.ex`)

The page shows:

1. A static purple upgrade banner (plan check should be added server-side once billing state is available in socket assigns)
2. A domain table with the managed subdomain row + any custom domain rows
3. Per-domain "Verify DNS" and "Remove" buttons (`phx-click` events: `verify_domain`, `remove_domain`)
4. An empty-state card when no custom domains exist
5. A DNS setup reference card showing CNAME record details

### Event Handlers to Implement

The following `handle_event` clauses are expected but **not yet implemented** in `page_live.ex`:

```elixir
def handle_event("verify_domain", %{"domain_id" => id}, socket) — trigger DNS check
def handle_event("remove_domain", %{"domain_id" => id}, socket) — archive CustomDomain record
```

### Cloudflare OAuth Integration (future)

When `dns_provider == "cloudflare"`, the wizard should redirect to Cloudflare OAuth
to obtain an API token scoped to the zone. The token should then be used to:

1. Look up the zone for the supplied domain
2. Create the CNAME record via the Cloudflare API
3. Poll until the record is visible, then call `:mark_active`
   Store the zone ID via the `:set_provider` action (it will be encrypted at rest).
