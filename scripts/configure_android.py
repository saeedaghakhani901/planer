from pathlib import Path
p = Path('android/app/src/main/AndroidManifest.xml')
if not p.exists():
    raise SystemExit('AndroidManifest.xml not found. Run flutter create first.')
s = p.read_text(encoding='utf-8')
s = s.replace('android:label="planer"', 'android:label="پلنر"')
permissions = [
    '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
    '    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
    '    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>',
]
for item in permissions:
    if item.split('android:name="')[1].split('"')[0] not in s:
        s = s.replace('<application', item + '\n    <application', 1)
receiver = '''        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
'''
if 'ScheduledNotificationReceiver' not in s:
    s = s.replace('</application>', receiver + '    </application>')
p.write_text(s, encoding='utf-8')
print('Android manifest configured.')
