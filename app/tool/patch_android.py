"""`flutter create` жасаған android/app/build.gradle.kts файлына керекті баптауларды қосады.

CI-де әр құрастыру алдында іске қосылады (Flutter нұсқасы жаңарса да жұмыс істеуі үшін).
"""
import re
import sys
from pathlib import Path

path = Path(__file__).resolve().parent.parent / "android" / "app" / "build.gradle.kts"
s = path.read_text(encoding="utf-8")


def must(pattern: str, repl: str, text: str) -> str:
    new, n = re.subn(pattern, repl, text, count=1)
    if n != 1:
        sys.exit(f"patch_android: '{pattern}' табылмады — build.gradle.kts үлгісі өзгерген")
    return new


if "isCoreLibraryDesugaringEnabled" not in s:
    s = must(r"compileOptions\s*\{", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", s)

if "maxOf(24" not in s:
    s = must(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = maxOf(24, flutter.minSdkVersion)", s)

if 'create("release")' not in s:
    s = must(r"\n([ \t]*)buildTypes\s*\{", r'''
\1signingConfigs {
\1    create("release") {
\1        val ks = System.getenv("KEYSTORE_PATH")
\1        if (ks != null) {
\1            storeFile = file(ks)
\1            storePassword = System.getenv("KEYSTORE_PASSWORD")
\1            keyAlias = System.getenv("KEY_ALIAS")
\1            keyPassword = System.getenv("KEY_PASSWORD")
\1        }
\1    }
\1}

\1buildTypes {''', s)
    s = must(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
             'signingConfig = if (System.getenv("KEYSTORE_PATH") != null) signingConfigs.getByName("release") '
             'else signingConfigs.getByName("debug")\n'
             '            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")', s)

if "desugar_jdk_libs" not in s:
    s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'

path.write_text(s, encoding="utf-8")
print("patch_android: дайын")
