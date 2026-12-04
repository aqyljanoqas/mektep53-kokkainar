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


# lintVital Firebase плагинінде құлап қалады (lint-тің өз қатесі) — release құрастыруда өшіреміз
if "checkReleaseBuilds" not in s:
    s = must(r"\nandroid\s*\{", "\nandroid {\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }", s)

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

# Firebase: google-services.json болса ғана (CI оны GOOGLE_SERVICES_JSON құпиясынан жазады)
if (path.parent / "google-services.json").exists():
    if 'id("com.google.gms.google-services")' not in s:
        s = must(r'(id\("com\.android\.application"\)[^\n]*\n)', r'\1    id("com.google.gms.google-services")\n', s)
    settings = path.parent.parent / "settings.gradle.kts"
    st = settings.read_text(encoding="utf-8")
    if "com.google.gms.google-services" not in st:
        new, n = re.subn(r'(id\("com\.android\.application"\)[^\n]*\n)',
                         r'\1    id("com.google.gms.google-services") version "4.4.2" apply false\n', st, count=1)
        if n != 1:
            sys.exit("patch_android: settings.gradle.kts-те com.android.application табылмады")
        settings.write_text(new, encoding="utf-8")
    print("patch_android: Firebase қосылды")
else:
    print("patch_android: google-services.json жоқ — Firebase-сіз құрастырылады")

path.write_text(s, encoding="utf-8")
print("patch_android: дайын")
