{{flutter_js}}
{{flutter_build_config}}

// Signs the app's own font does not have would be fetched from Google. An address of our own prevents that.
_flutter.loader.load({ config: { fontFallbackBaseUrl: 'no-other-fonts/' } });

window.addEventListener('flutter-first-frame', () => document.getElementById('start')?.remove());
