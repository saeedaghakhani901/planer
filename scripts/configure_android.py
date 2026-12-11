from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def find_block(text: str, name: str):
    match = re.search(r'\b' + re.escape(name) + r'\s*\{', text)
    if not match:
        return None
    opening = text.find('{', match.start())
    depth = 0
    quote = None
    escaped = False
    for i in range(opening, len(text)):
        ch = text[i]
        if quote:
            if escaped:
                escaped = False
            elif ch == '\\':
                escaped = True
            elif ch == quote:
                quote = None
            continue
        if ch in ('"', "'"):
            quote = ch
        elif ch == '{':
            depth += 1
        elif ch == '}':
            depth -= 1
            if depth == 0:
                return opening, i
    raise SystemExit(f'Unclosed Gradle block: {name}')


def ensure_line_in_block(text: str, block_name: str, line: str, create_if_missing=False):
    block = find_block(text, block_name)
    if block is None:
        if not create_if_missing:
            raise SystemExit(f'Required Gradle block not found: {block_name}')
        text = text.rstrip() + f'\n\n{block_name} {{\n    {line}\n}}\n'
        return text
    opening, closing = block
    body = text[opening + 1:closing]
    # Compare normalized code line to avoid duplicate insertion.
    normalized = line.strip()
    if normalized not in [ln.strip() for ln in body.splitlines()]:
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

    text = ensure_line_in_block(text, 'compileOptions', setting)
    text = ensure_line_in_block(text, 'dependencies', dependency, create_if_missing=True)
    path.write_text(text, encoding='utf-8')
    print(f'Configured core library desugaring in {path}')


# Configure Android manifest.
manifest = ROOT / 'android' / 'app' / 'src' / 'main' / 'AndroidManifest.xml'
if not manifest.exists():
    raise SystemExit(f'AndroidManifest.xml not found: {manifest}. Run flutter create first.')

s = manifest.read_text(encoding='utf-8')
s = re.sub(r'android:label="[^"]*"', 'android:label="پلنر"', s, count=1)
permissions = [
    'android.permission.POST_NOTIFICATIONS',
    'android.permission.RECEIVE_BOOT_COMPLETED',
    'android.permission.SCHEDULE_EXACT_ALARM',
]
for permission in permissions:
    if f'android:name="{permission}"' not in s:
        s = s.replace('<application', f'    <uses-permission android:name="{permission}"/>\n    <application', 1)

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
if 'com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver' not in s:
    s = s.replace('</application>', receiver + '    </application>')
manifest.write_text(s, encoding='utf-8')
print('Android manifest configured.')

# Flutter can generate either Groovy or Kotlin DSL Gradle files.
groovy = ROOT / 'android' / 'app' / 'build.gradle'
kotlin = ROOT / 'android' / 'app' / 'build.gradle.kts'
if kotlin.exists():
    configure_gradle(kotlin, True)
elif groovy.exists():
    configure_gradle(groovy, False)
else:
    raise SystemExit('Neither android/app/build.gradle nor android/app/build.gradle.kts was found.')
