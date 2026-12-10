from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1] if Path(__file__).resolve().parent.name == 'scripts' else Path('.')


def find_block(text: str, keyword_pattern: str):
    match = re.search(keyword_pattern + r"\s*\{", text)
    if not match:
        return None
    opening = text.find('{', match.start())
    depth = 0
    for i in range(opening, len(text)):
        if text[i] == '{':
            depth += 1
        elif text[i] == '}':
            depth -= 1
            if depth == 0:
                return opening, i
    raise SystemExit(f'Could not find closing brace for {keyword_pattern}')


def ensure_block_line(text: str, keyword_pattern: str, line: str):
    block = find_block(text, keyword_pattern)
    if block is None:
        raise SystemExit(f'Required Gradle block not found: {keyword_pattern}')
    opening, closing = block
    body = text[opening + 1:closing]
    if line.strip() not in body:
        text = text[:closing].rstrip() + '\n    ' + line + '\n' + text[closing:]
    return text


def configure_gradle(path: Path, kotlin_dsl: bool):
    text = path.read_text(encoding='utf-8')
    if kotlin_dsl:
        setting = 'isCoreLibraryDesugaringEnabled = true'
        dependency = 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
    else:
        setting = 'coreLibraryDesugaringEnabled true'
        dependency = "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'"

    text = ensure_block_line(text, r'compileOptions', setting)
    text = ensure_block_line(text, r'dependencies', dependency)
    path.write_text(text, encoding='utf-8')
    print(f'Configured core library desugaring in {path}')


# Configure Android manifest (app label and notification permissions/receivers).
manifest = ROOT / 'android/app/src/main/AndroidManifest.xml'
if not manifest.exists():
    raise SystemExit(f'AndroidManifest.xml not found: {manifest}. Run flutter create first.')

s = manifest.read_text(encoding='utf-8')
s = s.replace('android:label="planer"', 'android:label="پلنر"')
permissions = [
    '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
    '    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
    '    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>',
]
for item in permissions:
    permission_name = item.split('android:name="')[1].split('"')[0]
    if f'android:name="{permission_name}"' not in s:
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
manifest.write_text(s, encoding='utf-8')
print('Android manifest configured.')

# Flutter may generate either Groovy or Kotlin DSL Gradle files.
groovy = ROOT / 'android/app/build.gradle'
kotlin = ROOT / 'android/app/build.gradle.kts'
if kotlin.exists():
    configure_gradle(kotlin, True)
elif groovy.exists():
    configure_gradle(groovy, False)
else:
    raise SystemExit('Neither android/app/build.gradle nor android/app/build.gradle.kts was found.')
