# 🎨 The Login Page for Windows and Linux

On Windows and Linux people log in on a page of your site. This guide is for those who want to change it: if the page created by the plugin is fine for you, the [README](../README.md#windows-and-linux) is all you need.

| You want                                         | Read                                                    |
| ------------------------------------------------ | ------------------------------------------------------- |
| Your texts, logo, colors or layout               | [Customize the page](#customize-the-page)               |
| Your own HTML **and** JavaScript, or a framework | [Write your own page](#write-your-own-page)             |
| To choose the browser, or to bring your app back | [In your app](#in-your-app)                             |
| To know what happens to the token                | [Security](#security)                                   |

**How it works.** `signIn()` opens the page in the browser. The page shows Telegram's login, and sends the ID token to the app, which listens on `127.0.0.1` until the login ends. The browser then goes back to the page, which tells the user to return to the app.

---

## Publish the page

- **The address must not change** when you open the page. Some sites remove `.html` from it: in that case, use the address without the extension in BotFather and in `loginPage`.
- **After upgrading the plugin**, run `dart run telegram_native_login:create_login_page` again. It updates `telegram-login.js` and never touches your `telegram-login.html`.
- **If your site caches scripts for a long time**, change the address of the script in the page after an upgrade, for example to `telegram-login.js?v=2`.
- **If your site uses Rocket Loader** of Cloudflare, add `data-cfasync="false"` to the scripts of the page.

---

## Customize the page

`telegram-login.html` is yours: change whatever you like, or replace it all. It only has to load these two scripts at the end of the body, in this order:

```html
<script src="https://oauth.telegram.org/js/telegram-login.js"></script>
<script src="telegram-login.js"></script>
```

For a page with its own style, look at [the one of the example](../example/login_page).

### Texts

`data-when` says in which statuses an element is visible:

```html
<p data-when="ready incomplete" hidden>Welcome! Log in to continue.</p>
<p data-when="success" hidden>All done, you can close this page.</p>
```

| Status       | Meaning                                             |
| ------------ | --------------------------------------------------- |
| `ready`      | The user can log in                                 |
| `incomplete` | The user closed Telegram's popup, and can try again |
| `success`    | The app received the login                          |
| `failed`     | The login failed, and the app knows why             |
| `invalid`    | The page was not opened by the app                  |

For your styles, the status is also in `<html data-status="…">`.

### Button

Use the one of Telegram, with any of the styles `square`, `outlined`, `icon` and `shine`, or one of your own with `data-login`:

```html
<button class="tg-auth-button" data-style="outlined square">Log in</button>
<button class="my-button" data-login>Continue with Telegram</button>
```

### User

After the login, the page fills the elements with `data-user`, and hides the ones that Telegram did not provide: `photo` (on an `<img>`), `initial`, `name`, `username` and `phone`. Without these elements, the page does not keep any data of the user.

### Language

Pass `lang` from the app. It applies to the page and to Telegram's popup:

```dart
TelegramDesktopConfig(
  loginPage: 'https://example.com/telegram-login.html',
  pageParameters: {'lang': 'it'},
)
```

Write the texts in all your languages, and hide the ones that do not apply:

```html
<p data-when="ready" hidden>
  <span lang="en">Log in to continue to the app.</span>
  <span lang="it">Accedi per continuare nell'app.</span>
</p>
```

```css
/* Italian for Italian, and English for every other language. */
html:lang(it) [lang="en"], html:not(:lang(it)) [lang="it"] { display: none; }
```

### Anything else

`pageParameters` accepts any value, such as the theme of the app. The page receives them all in the `telegramlogin` event, at every change of status. Listen to it from a script loaded **before** `telegram-login.js`:

```js
document.addEventListener('telegramlogin', ({ detail }) => {
  document.documentElement.dataset.theme = detail.parameters.theme;
  if (detail.status === 'success') celebrate(detail.user);
});
```

The `Content-Security-Policy` of the page only allows files of your own site, and images from anywhere. To load fonts or scripts from elsewhere, add their origin to it.

---

## Write your own page

The app does not care how the page is made: it only needs the page to follow this contract. It is part of the public API of the plugin: a change that breaks your page is a breaking change.

### 1. The app opens your page

The parameters come after the `#` of the address, encoded like a query:

```text
https://example.com/login#client_id=123456789&scope=profile+phone&port=53124&state=Jx0…
```

| Parameter   | What it is                                                                         |
| ----------- | ---------------------------------------------------------------------------------- |
| `client_id` | The client ID of the bot                                                           |
| `scope`     | What to ask for, separated by spaces: `profile`, `phone`, `write`. It can be empty |
| `nonce`     | The nonce passed to `signIn()`, if there is one                                    |
| `port`      | The port on which the app listens                                                  |
| `state`     | The secret of this login. The app ignores the answers without it                   |
| others      | Your `pageParameters`                                                              |

### 2. Your page asks Telegram

Load `https://oauth.telegram.org/js/telegram-login.js` and call `Telegram.Login.auth(options, callback)` **from a click**, or the browser blocks the popup. The options are `client_id`, `scope` as a list, `nonce`, and optionally `lang`. The callback receives an `id_token` or an `error`.

### 3. Your page answers the app

Submit a form with `POST` to `http://127.0.0.1:<port>/?state=<state>`, with **one** of these fields:

| Field      | Value                              | What `signIn()` does                                |
| ---------- | ---------------------------------- | --------------------------------------------------- |
| `id_token` | The token, as Telegram returned it | Completes with the user                             |
| `error`    | `popup_closed`                     | Fails with `cancelled`                              |
| `error`    | `access_denied`                    | Fails with `accessDenied`                           |
| `error`    | `library_not_loaded`               | Fails with `network`                                |
| `error`    | Any other text                     | Fails with `server`, and the text is in the message |

### 4. The app sends the user back

The browser returns to your page. After the `#` there are now your `pageParameters` and `outcome`, which is `success` or `failed`: show the user how it went.

### A complete page

It works as it is. `login.html`:

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Log in to My App</title>
</head>
<body>
  <p id="message">Log in to continue to My App.</p>
  <button id="login" hidden>Continue with Telegram</button>

  <script src="https://oauth.telegram.org/js/telegram-login.js"></script>
  <script src="login.js"></script>
</body>
</html>
```

`login.js`:

```js
const params = new URLSearchParams(location.hash.slice(1));
const message = document.getElementById('message');
const button = document.getElementById('login');

// Submits a form, as in step 3. The browser leaves the page, then comes back.
function answerApp(name, value) {
  const state = encodeURIComponent(params.get('state'));
  const form = document.createElement('form');
  form.method = 'POST';
  form.action = `http://127.0.0.1:${params.get('port')}/?state=${state}`;
  const field = document.createElement('input');
  field.type = 'hidden';
  field.name = name;
  field.value = value;
  form.append(field);
  document.body.append(form);
  form.submit();
}

function logIn() {
  const options = {
    client_id: params.get('client_id'),
    scope: params.get('scope').split(' ').filter(Boolean),
    nonce: params.get('nonce') ?? undefined,
  };
  Telegram.Login.auth(options, ({ id_token, error }) => {
    if (id_token) {
      answerApp('id_token', id_token);
    } else if (error === 'popup_closed') {
      message.textContent = 'Not finished yet. Try again when you are ready.';
    } else {
      answerApp('error', error);
    }
  });
}

if (params.has('outcome')) {
  message.textContent = params.get('outcome') === 'success'
    ? 'Done! You can go back to My App.'
    : 'The login failed. Try again from My App.';
} else if (!/^\d{1,5}$/.test(params.get('port') ?? '')) {
  message.textContent = 'Open My App to log in.';
} else if (!window.Telegram?.Login) {
  answerApp('error', 'library_not_loaded');
} else {
  button.hidden = false;
  button.addEventListener('click', logIn);
}
```

### Rules to follow

- **Check that `port` is a number** before using it. Otherwise a crafted link could send the token of your users to another site.
- **Use a form, not `fetch`**: browsers restrict the requests that a website makes to the user's computer.
- **Read the parameters before your framework does.** Routers that keep their routes after `#` replace them: do not use one on this page.
- **Do not redirect** from the address that you registered to another one.
- **Keep the token in the page**: do not log it, and do not send it to analytics.
- **Send the right headers, if you send any.** `Cross-Origin-Opener-Policy` must be `same-origin-allow-popups`. A `Content-Security-Policy` must allow `https://oauth.telegram.org` in `script-src`, inline styles in `style-src`, and `http://127.0.0.1:*` in `form-action`.

---

## In your app

**Choose the browser.** The plugin opens the default one, on Linux with `xdg-open`. Set `openBrowser` to do it your way, for example with [`url_launcher`](https://pub.dev/packages/url_launcher):

```dart
TelegramDesktopConfig(
  loginPage: 'https://example.com/telegram-login.html',
  openBrowser: (uri) async {
    if (!await launchUrl(uri)) throw Exception('There is no browser.');
  },
)
```

**Bring your app back.** The browser stays in front after the login. To show your window again, use a package such as [`window_manager`](https://pub.dev/packages/window_manager):

```dart
final result = await telegramLogin.signIn();
await windowManager.show();
await windowManager.focus();
```

**Give up after a while.** If the user closes the browser, `signIn()` keeps waiting. Besides a button that calls `cancel()`, you can set a limit:

```dart
final timeout = Timer(const Duration(minutes: 5), telegramLogin.cancel);
try {
  final result = await telegramLogin.signIn();
} finally {
  timeout.cancel();
}
```

---

## Security

- The page holds no secrets, and your site receives nothing: browsers do not send what follows `#`, and the token goes straight from the browser to the app.
- The app only listens on `127.0.0.1`, on a random port, during a login, and only accepts requests with the random secret of that login.
- The page created by the plugin deletes the data of the user as soon as it shows it, and its `Content-Security-Policy` lets it send the token only to the computer it runs on.

---

## Troubleshooting

**The popup says `redirect_uri required`.** The address in the browser is not the one registered in BotFather.

**The page always says to start the login from the app.** Your site redirects to another address and loses what follows `#`. Set the final address as the `loginPage`.

**After the login, the browser cannot connect to `127.0.0.1`.** The login was cancelled, or the app was closed. Start again from the app.

**Every login looks not completed.** Your site sends `Cross-Origin-Opener-Policy: same-origin`. Change it to `same-origin-allow-popups`.
