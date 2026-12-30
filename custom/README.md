# Leaf Admin fork

Sync-friendly sidebar integration. The dashboard and the HTTP controller speak only `Leaf::Contract`. A future adapter maps any external payload into that shape; the Vue panel does not change.

## Core files this fork touches

- `config/application.rb` — eager-loads `custom/app/controllers`, `custom/app/services`, `custom/app/models`, `custom/app/policies`, `custom/app/presenters`, `custom/app/listeners`, and `custom/app/jobs` when those directories exist, as separate Zeitwerk roots. It also adds `custom/db/migrate` and `custom/app/views`. While the application class loads, it requires `custom/lib/custom.rb` so `module Custom` exists before `prepend_mod_with`, then requires `custom/config/initializers/branding.rb`, `custom/config/initializers/kanban.rb`, and `custom/config/initializers/whatsapp_calling.rb`. That directory is not an autoload path. The require is the seam.
- `config/routes.rb` — Kanban API under `/api/v1/accounts/:account_id/kanban/`: boards, `boards/:id/steps`, `boards/:id/update_inboxes`, `boards/:id/update_agents`, tasks, `tasks/:id`, and `POST tasks/:id/move`.
- `app/views/api/v1/conversations/partials/_conversation.json.jbuilder` — conversation payload includes `kanban_task`.
- `app/javascript/dashboard/routes/dashboard/dashboard.routes.js` — Kanban board route.
- `app/javascript/dashboard/routes/dashboard/settings/integrations/integrations.routes.js` — Kanban settings under Integrations.
- `config/integration/apps.yml` and `config/locales/en.yml` — Kanban integration catalog entry.
- `app/javascript/dashboard/components-next/sidebar/Sidebar.vue` — Kanban menu entry, shown only when the integration is enabled.
- `app/controllers/api/v1/accounts_controller.rb` — permits `custom_dashboard_script` on account update and stores it in account settings.
- `app/javascript/dashboard/routes/dashboard/settings/account/Index.vue` — renders the custom dashboard script editor for administrators.
- `app/javascript/dashboard/App.vue` — injects the current account `custom_dashboard_script` into the dashboard as `#custom-account-dashboard-script`.
- `app/javascript/dashboard/i18n/locale/en/generalSettings.json` — English strings for the custom dashboard script editor.
- `app/javascript/dashboard/composables/useUISettings.js` and `app/javascript/dashboard/routes/dashboard/conversation/ContactPanel.vue` — conversation sidebar block for the card step.
- `app/javascript/dashboard/helper/actionCable.js` — `kanban.task.updated` and `kanban.task.deleted`.
- `vite.shared.ts` — `custom` alias for `custom/app/javascript`.
- `tailwind.config.js` — `custom/app/javascript` so the incoming call card keeps its position classes.
- `app/javascript/dashboard/i18n/locale/en/kanban.json`, `en/settings.json`, and `en/conversation.json` — English Kanban strings.
- `app/views/widgets/show.html.erb` — `disableBranding: true`. The widget hides the Chatwoot mark without turning on the `disable_branding` feature. The help center footer is unchanged.
- `config/initializers/01_inject_enterprise_edition_module.rb` — `const_get_maybe_false` must return nil, not false, when the receiver is not a module or the constant is missing. `&&` used to return boolean false, and the next lookup called `const_defined?` on that false. `const_defined?(name, false)` does not trigger Zeitwerk, so `Enterprise` can be missing at that moment too.
- `config/application.rb` — adds `custom/app/views` to the view paths so the public RustDesk setup page can render from `custom/`.
- `config/routes.rb` — Leaf routes under `integrations/leaf`: `GET customer`, `GET invoices`, `POST payment`, `POST unblock`, `POST disconnect`, `POST clear_mac`, `POST test`. Redirect token routes: `POST /api/v1/accounts/:account_id/redirect_tokens` and `POST /api/v1/widget/redirect_token`. RustDesk routes: `GET/PATCH /api/v1/accounts/:account_id/rustdesk/settings`, `GET/POST /api/v1/accounts/:account_id/rustdesk/session`, `POST /api/v1/accounts/:account_id/rustdesk/client_setup`, and public `GET /rustdesk/setup/:token` plus the generated scripts.
- `config/initializers/cors.rb` — CORS for `POST /api/v1/widget/redirect_token`.
- `app/javascript/entrypoints/sdk.js`, `app/javascript/sdk/IFrameHelper.js`, and `app/javascript/sdk/redirectToken.js` — read the redirect fragment, resolve the token, and open the website widget as that contact.
- `app/presenters/conversations/event_data_presenter.rb` — webhook payload carries `redirect_origin_display_id` when the conversation stored that key.
- `app/services/whatsapp/providers/whatsapp_cloud_service.rb` — text sends go through `WhatsappCloudTextDelivery`, which keeps the CTA button and the upstream `messaging_account_params`.
- `app/javascript/widget/App.vue` and `app/javascript/widget/helpers/conversationRoute.js` — after messages load, an open widget on the home route with messages switches to the conversation thread.
- `app/helpers/super_admin/features.yml` — the SAML card stays enabled only when the installation is Enterprise and the pricing plan is not `community`.
- `config/integration/apps.yml` — `leaf_admin` catalog entry, `hook_type: inbox`, `allow_multiple_hooks: true`. `visible_properties` stays `system_url` only, so the API key is never returned to the browser.
- `app/controllers/api/v1/accounts/integrations/hooks_controller.rb` — each `leaf_admin` registration has its own `system_url` and `api_key`. Create and update require `inbox_ids` for one or more inboxes of the account. A blank `api_key` on update keeps that registration's stored key. An inbox belongs to only one registration.
- `config/locales/en.yml` — English `integration_apps.leaf_admin` copy.
- `config/locales/pt_BR.yml` — Portuguese `integration_apps.leaf_admin` copy.
- `app/javascript/dashboard/composables/useUISettings.js` — `leaf_customer` is the first default sidebar item. A saved order that omits it gets the item inserted at the front. The contact sidebar is open when `is_contact_sidebar_open` is unset, and a saved `false` stays closed.
- `app/javascript/dashboard/routes/dashboard/conversation/ContactPanel.vue` — one accordion, shown when the conversation inbox is one of the enabled `leaf_admin` inbox hooks. The accordion is open when `is_leaf_customer_open` is unset.
- `app/javascript/dashboard/components/widgets/conversation/ConversationHeader.vue` — Remote access button that starts a RustDesk session on the open conversation.
- `app/javascript/dashboard/routes/dashboard/settings/settings.routes.js` — administrator route `settings/rustdesk`.
- `app/javascript/dashboard/components-next/sidebar/Sidebar.vue` — Settings entry for remote access.
- `app/javascript/dashboard/i18n/locale/en/conversation.json` and `app/javascript/dashboard/i18n/locale/en/settings.json` — English remote-access strings.
- `config/locales/en.yml` — English subscriber message and private-note copy.
- `app/javascript/dashboard/routes/dashboard/settings/integrations/LeafHookSettings.vue` — lists one row per Leaf system, the same layout as the webhook list: system URL, selected inboxes, and edit and delete actions. Add integration opens another URL, key, and inbox selection. An inbox already used by one system is not offered to the others.
- `app/javascript/dashboard/i18n/locale/en/conversation.json` — English sidebar strings.
- `app/javascript/dashboard/i18n/locale/pt_BR/conversation.json` — Portuguese sidebar strings.
- `public/dashboard/images/integrations/leaf_admin.png` — light logo.
- `public/dashboard/images/integrations/leaf_admin-dark.png` — dark logo.

## Kanban

The agent does not store the funnel. It calls this API with the administrator `Api-Access-Token`. Create and update bodies wrap `board`, `step`, or `task`. Move is `POST /kanban/tasks/:id/move` with `board_step_id` and optional `insert_before_task_id`. `GET /conversations/:id` includes `kanban_task` with the board, current step, and card fields used by `kanban_move_card` and `update_kanban_task`. Binding an inbox to a board creates a card when a conversation starts on that inbox. One conversation has one card. Kanban stays off until an administrator enables it in Settings → Integrations. Board setup, stages, colors, inboxes, and who can see the board live on that page. The board itself only adds tasks and moves cards.

## New code

- `custom/lib/custom.rb` — empty `module Custom`, required at boot. Leaf code stays under `Leaf::`. The initializer must still return nil rather than false when a `Custom::` or `Enterprise::` constant is missing. It also requires `custom/config/initializers/custom_script.rb`.
- `custom/app/services/custom/branding.rb` — `Custom::Branding.apply!`
- `custom/config/initializers/branding.rb` — applies branding once per process and prepends the plan reset hook
- `custom/bin/check_seams.rb` — checks the fork seams after an upstream merge, including Kanban, Leaf boot, branding, redirect tokens, WhatsApp CTA delivery, the widget conversation thread, RustDesk remote access, and WhatsApp calling
- `custom/config/initializers/kanban.rb` — prepends Kanban conversation payload, account associations, and ActionCable handlers
- `custom/config/initializers/custom_script.rb` — adds `custom_dashboard_script` to `Account` settings via `store_accessor`
- `custom/app/javascript/dashboard/CustomScriptSettings.vue` — administrator editor for the account dashboard script
- `custom/db/migrate/20261226030733_create_kanban_tables.rb` — boards, steps, and tasks
- `custom/db/migrate/20261226030734_create_kanban_join_tables.rb` — inbox and agent bindings, conversation links
- `custom/app/javascript/kanban/` — board with drag and drop, conversation sidebar card, ActionCable handlers
- `custom/app/javascript/api/kanban.js` — dashboard Kanban client
- `public/brand-assets/leaf/logo.png`, `logo_dark.png`, `logo_thumbnail.png`, and `favicon.png` — Leaf Agent marks. The original files in `public/brand-assets/` and `public/favicon-*.png` stay untouched.
- `custom/app/controllers/api/v1/accounts/integrations/leaf_controller.rb`
- `custom/app/services/leaf/client.rb`
- `custom/app/services/leaf/http_adapter.rb`
- `custom/app/services/leaf/contract.rb`
- `custom/app/services/leaf/mock_adapter.rb`
- `custom/bin/publish-image.sh`
- `custom/bin/publish-connector-image.sh`
- `custom/app/services/leaf/fixtures/customers.json` plus `pix.png` and `boleto.pdf` (encoded into the payment payload at runtime)
- `app/javascript/dashboard/api/leaf.js`
- `app/javascript/dashboard/components-next/leaf/LeafCustomerPanel.vue`
- `custom/app/services/leaf/contact_attribute.rb` — creates the contact attribute `cpf_cnpj` when it is missing
- `custom/app/models/rustdesk/setting.rb` and `custom/app/models/rustdesk/session.rb` — account RustDesk settings and conversation sessions
- `custom/app/services/rustdesk/session_creator.rb` — records an operator-entered session, messages the subscriber, and writes the password in a private note
- `custom/app/services/rustdesk/client_config.rb`, `client_setup_scripts.rb`, `client_setup_sender.rb`, `client_setup_token.rb`, and `client_setup_url.rb` — build the official-client config and the unattended install scripts from the saved host and public key
- `custom/app/controllers/api/v1/accounts/rustdesk/settings_controller.rb`, `sessions_controller.rb`, and `client_setups_controller.rb`
- `custom/app/controllers/rustdesk/client_setups_controller.rb` and `custom/app/views/rustdesk/client_setups/show.html.erb` — public setup page and script download
- `custom/docs/rustdesk.md` and `custom/docs/rustdesk-compose.yml` — Docker server setup and client configuration
- `app/javascript/dashboard/api/rustdesk.js`
- `app/javascript/dashboard/components-next/rustdesk/RustdeskRemoteAccessButton.vue`
- `app/javascript/dashboard/routes/dashboard/settings/rustdesk/` — settings page
- `db/migrate/20261226035002_create_rustdesk_remote_access.rb`

## WhatsApp calling

Native Chatwoot calling stays off. `channel_voice` and `calling_enabled` are not used. Custom code lives under `custom/`. LiveKit, Egress, and `leaf-whatsapp-connector` stay outside the Chatwoot image; see `deploy/whatsapp-calling` and `leaf-whatsapp-connector`. The Chatwoot image build ignores those directories.

Rails and Sidekiq must share `/app/storage`. The recording job runs on Sidekiq and writes the Active Storage blob there; Rails serves `/rails/active_storage/disk`. Both processes also need `/var/leaf/recordings` mounted from the same volume as Egress.

Docker Compose replaces a service `volumes` list when that service redefines `volumes`. An overlay that mounts only the recordings volume drops `storage_data:/app/storage` from Rails and Sidekiq. Each process then keeps Active Storage on its own container disk, the blob stays in the database, and `/rails/active_storage/disk` returns 404. Keep both mounts. See `deploy/whatsapp-calling/chatwoot-volumes.example.yml`.

Core seams for this feature:

- `config/routes.rb` — `namespace :leaf_whatsapp_calling`
- `config/application.rb` — `custom/app/jobs` and the WhatsApp calling initializer
- `app/javascript/dashboard/helper/actionCable.js` — `leaf.whatsapp_call.updated`
- `app/javascript/dashboard/components/widgets/conversation/ConversationHeader.vue` — call button
- `app/javascript/dashboard/routes/dashboard/Dashboard.vue` — incoming call host
- `tailwind.config.js` — scan `custom/app/javascript` for call card classes
- `app/javascript/dashboard/routes/dashboard/settings/settings.routes.js` — settings route
- `app/javascript/dashboard/components-next/sidebar/Sidebar.vue` — settings entry
- `app/javascript/dashboard/i18n/locale/en/leafWhatsappCalling.json`, `app/javascript/dashboard/i18n/locale/pt_BR/leafWhatsappCalling.json`, `config/locales/en.yml`, and `config/locales/pt_BR.yml`

`Leaf::Client.build` uses `Leaf::HttpAdapter` (`system_url` + `/api/v2`, header `x-auth-header`). TLS verification is off only for those Leaf requests. `Leaf::MockAdapter` stays in the repo and is not used for an enabled hook. `POST test` calls `GET /integrations/contracts?limit=1`. The controller requires an enabled `Integrations::Hook` with `app_id` `leaf_admin`.

Publish with `bash custom/bin/publish-image.sh local` (`localhost:5000/leaf-agent:latest` and `:<sha>`) or `bash custom/bin/publish-image.sh remote` (`$LEAF_REGISTRY/leaf-agent`, same tags).

Publish the connector with `bash custom/bin/publish-connector-image.sh local` (`localhost:5000/leaf-whatsapp-connector:latest` and `:<sha>`) or `bash custom/bin/publish-connector-image.sh remote` (`$LEAF_REGISTRY/leaf-whatsapp-connector`, same tags).

## Contact API contract

Lookup uses the existing contact fields only, digits only, in this order:

1. `custom_attributes["cpf_cnpj"]`
2. `phone_number`

There is no new contact column, no Contact model change, and no contact strong-params change. Blank values are skipped. Saving a Leaf registration, and loading the customer in the sidebar, creates the contact attribute definition `cpf_cnpj` with display name CPF/CNPJ when the account does not have it. An existing definition is left as it is, including on accounts that already have the integration. The sidebar shows that value even when the lookup fails, saves it on the contact, and reloads the lookup. A selected `contractId` is checked against that contact before Leaf is called for the connection or the delayed invoices.

## Adapters

Public client methods return `Leaf::Contract` hashes only. Omit a key when the adapter has no value. Map the Leaf response inside `Leaf::HttpAdapter` and `Leaf::Client`, then build the hash with `Leaf::Contract`. The PPPoE password never leaves that mapping.

`Leaf::HttpAdapter` calls `system_url` + `/api/v2` with header `x-auth-header`. TLS verification is off only for those requests (`verify: false`), and they do not follow redirects. Other Chatwoot HTTP clients keep verification on. Each Leaf request, including the settings test, is logged at debug with the method, URL, HTTP status, `statusCode`, `detailCode`, and `detailDescription`. The log does not include the API key or `x-auth-header`.

Customer lookup (`GET customer`) searches contracts by document digits, then phone digits. Rows are grouped into cadastros: an explicit `customerId`, `clientId`, or `customer.id` when present, otherwise document digits plus the name, otherwise the name, and a blank name stays its own row. The response does not merge those cadastros into one customer. It returns `found`, `customer_id`, and `customer` for the selected group, plus `customers` (`id`, `name`) when more than one cadastro matches. `customer` has `name`, `registration_status` (`active` → `ativo`, `blocked` → `bloqueado`), that cadastro's `contracts` (`number`, `label`), and `connection` for the selected contract when it has a `connectionId`. A blank `contract_number` uses the first contract of that cadastro. Pass `customer_id` on customer, invoices, payment, unblock, disconnect, and clear MAC so only that cadastro's contracts match. An unknown id is 422 `not_found`.

`connection.username` is the PPPoE login. `blocked` follows the contract status. `last_log` is `auth.message` when present. ONU is included only for `ftth` when `gpon` has a serial and status: optional `rx_dbm`, and `error` when offline and the alarm is not `ND`. Without `connectionId`, the panel hides the connection, the ONU, and the three buttons.

Invoices (`GET invoices`) require `contract_number`. The server checks that id, then loads delayed billets (limit 5, due date ascending). `payment_methods` comes from that response (`pix`, `bankSlip`, `creditCard`). `POST payment` checks the billet id and the method, then returns PIX (`copy_paste`, `image_base64`), boleto (`pdf_base64` and/or `payment_url`), or card (`payment_url`).

Unblock calls extend, disconnect calls disconnect with `force: false`, and clear MAC calls clear-mac. Each returns a small contract object. The controller writes a private note in Portuguese for success and for failure, sent as the current user. The sentence names the customer, or the PPPoE login when the contract has no name. It does not include `detailDescription` or any other Leaf response text. The panel refreshes and does not write that note.

Open invoices carry the billet `status`. `delayed` becomes `atrasada`. `pending` and any other still-open status on that list becomes `pendente`.

`POST test` calls `GET /integrations/contracts?limit=1` and returns `{ "ok": true }` or 422 `invalid_credentials`. The request may include the system URL and API key currently in the form. A blank field falls back to the saved hook, so a test after save still uses both stored values. The live servlet sends `statusCode` and `detailCode` as names (`OK`, `ERROR`, `BAD_TOKEN`, `FORBIDDEN`); integer codes from the OpenAPI file are accepted too.

Stable 422 codes from the controller: `leaf_admin_not_enabled`, `unknown_method`, `unknown_invoice`, `missing_identifier`, `not_found`, `invalid_credentials`, `leaf_request_failed`. A `contract_number` that is not a digit string is also 422.

`Leaf::MockAdapter` stays in the repo and is not used for an enabled hook. Its cache, when the class is used directly, still lives in `Rails.cache`.

`leaf_admin` is an inbox hook with `allow_multiple_hooks`. Each registration has its own `system_url`, `api_key`, and one or more inboxes. A conversation uses the enabled hook whose inbox is that conversation's inbox, so two systems on the same account stay separate. An inbox cannot belong to two registrations. The settings page adds a second registration without changing the URL already stored on the first. `POST test` uses the URL and key in that form. A blank key falls back to the saved hook with that same URL. The migration `RelateLeafAdminHooksToAllInboxes` still copies each existing enabled account-level hook onto every inbox of that account, keeping that hook's URL, and disables the original.

## Remote access

Self-hosted RustDesk (`hbbs`/`hbbr`) has no API that creates a one-time remote session. Chatwoot records the session with the remote ID and password the agent reads from the subscriber client, then returns a connection URL. Settings → Remote access chooses a `rustdesk://` URL for the local client or a `https://rustdesk.com/web/` URL that opens in a new tab. The official RustDesk download does not include this server, so Chatwoot builds an unattended install script with the encoded server configuration already inside and sends the subscriber the script links. The subscriber message asks them to keep RustDesk open and accept the connection. The password is written in a private note. The session belongs to the account, conversation, and agent, and expires after the configured minutes. Administrators store the ID server host, public key, expiry, and open mode under Settings → Remote access, and turn remote access on or off there. The setting stays off by default. Agents receive whether remote access is enabled and configured, and which client to open. While it is off, the conversation button stays hidden. Later session reads do not return the password. Server and client setup are in `custom/docs/rustdesk.md`.

## Branding

`Custom::Branding.apply!` writes `INSTALLATION_NAME` and `BRAND_NAME` when the stored value is blank, `Chatwoot`, or `Leaf`. The new value is `Leaf Agent`. Any other stored name stays. Logo paths are written only when blank or still the Chatwoot path. A later manual logo path stays. `FAVICON` is written when it is blank.

| Key | Leaf Agent value | Values that get replaced |
| --- | --- | --- |
| `INSTALLATION_NAME` | `Leaf Agent` | blank, `Chatwoot`, or `Leaf` |
| `BRAND_NAME` | `Leaf Agent` | blank, `Chatwoot`, or `Leaf` |
| `LOGO` | `/brand-assets/leaf/logo.png` | blank, `/brand-assets/logo.svg`, or `/brand-assets/leaf/logo.svg` |
| `LOGO_DARK` | `/brand-assets/leaf/logo_dark.png` | blank, `/brand-assets/logo_dark.svg`, or `/brand-assets/leaf/logo_dark.svg` |
| `LOGO_THUMBNAIL` | `/brand-assets/leaf/logo_thumbnail.png` | blank, `/brand-assets/logo_thumbnail.svg`, or `/brand-assets/leaf/logo_thumbnail.svg` |
| `FAVICON` | `/brand-assets/leaf/favicon.png` | blank or `/brand-assets/leaf/favicon.svg` |

The boot initializer calls `apply!`. Saving a config clears `GlobalConfig` through the existing `after_commit`. If the database or the `installation_configs` table is missing (`db:create`), that boot call skips only `ActiveRecord::NoDatabaseError` and a missing-relation `ActiveRecord::StatementInvalid`. Other errors propagate.

Asset precompile skips that boot call when the process is `rake` and ARGV includes `assets:precompile`, and does not query `InstallationConfig`.

On the community plan, `Internal::ReconcilePlanConfigService#reconcile_premium_config` copies the Chatwoot premium defaults back. The prepended module calls `super`, then `Custom::Branding.apply!`, so the name becomes Leaf Agent again, the logos return to the Leaf paths, and a blank favicon is set to the Leaf PNG. The product name is not copied into Vue. The dashboard favicon link uses `FAVICON` when it is set, and the upstream PNG files otherwise.

The Super Admin alert “Unauthorized premium changes detected” is `CHATWOOT_INSTALLATION_CONFIG_RESET_WARNING`. Community reconcile sets it when an `enterprise/config/premium_installation_config.yml` value differs from the database. `premium_config_reset_required?` skips `INSTALLATION_NAME`, `BRAND_NAME`, `LOGO`, `LOGO_DARK`, and `LOGO_THUMBNAIL`, so those Leaf values do not create the warning; `BRAND_URL`, `TERMS_URL`, and every other premium key still do. `FAVICON` is not in that premium list. SAML is not one of those configs, and this fork does not write `ENABLE_SAML_SSO_LOGIN` or turn on the account `saml` flag.

On the community plan the same `perform` turns off an account `saml` flag that was already enabled. The Super Admin SAML card stays locked on the community plan. The `disable_branding` feature stays off. The widget seam is the literal `disableBranding: true` in `app/views/widgets/show.html.erb`.

After every upstream merge, run:

```sh
ruby custom/bin/check_seams.rb
```

The script is not part of a GitHub workflow. It exits 0 when every seam snippet is present, and exits 1 after printing each missing path and snippet.

## Mock fixtures

| Customer | CPF/CNPJ | Phone | Profile |
| --- | --- | --- | --- |
| Fibra Alfa LTDA | `11144477735` | `+5511987654321` | FTTH online, last log success, ONU online with serial and RX, ativo, contracts `1001` (PIX and boleto, `tit-2001`, `tit-2002`) and `1002` (card, `tit-2003`) |
| Provedor Exemplo LTDA | `52998224725` | `+5511912345678` | FTTH offline, blocked, password last log, ONU offline with serial and error text, suspenso, contract `2001`, overdue invoices including `tit-1001` |
| Rádio Serra ME | `11222333000181` | `+5521988887766` | radio, no last log, no ONU, no contracts, no invoices, ativo |
