import pathlib, re, shutil

main = pathlib.Path('android/app/src/main')
manifest = main / 'AndroidManifest.xml'
s = manifest.read_text(encoding='utf-8')
s = s.replace('<application',
              '<uses-permission android:name="android.permission.INTERNET"/>\n    <application android:usesCleartextTraffic="true"', 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="شات ستوديو"', s, count=1)
s = s.replace('@mipmap/ic_launcher', '@drawable/app_icon')
manifest.write_text(s, encoding='utf-8')
(main / 'res/drawable').mkdir(parents=True, exist_ok=True)
shutil.copy('native/app_icon.xml', main / 'res/drawable/app_icon.xml')
