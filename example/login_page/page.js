// The language of the browser. If the app asks for another one, telegram-login.js
// sets it. The page speaks Italian and Russian, and English to everyone else.
document.documentElement.lang = navigator.language.split("-")[0];
