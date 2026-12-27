#!/bin/sh
# Builds the libraries that go inside Morcego.app, in build/libs, from their official sources.
# Homebrew's only run on the macOS they were made for, and Morcego runs on older ones too.
set -eu
cd "$(dirname "$0")/.."
target=15.0
rtlsdr=2.0.3
rtlsdr_sum=851b87a62e548470c287c26669b83abb665d83bccb8d8492d07a697c7b9c4e37
libusb=1.0.30
libusb_sum=fea36f34f9156400209595e300840767ab1a385ede1dc7ee893015aea9c6dbaf

made="librtlsdr $rtlsdr, libusb $libusb, macOS $target, universal"
[ "$(cat build/libs/made 2>/dev/null)" = "$made" ] && exit 0
rm -rf build/libs
mkdir -p build/libs/src/rtlsdr build/libs/src/libusb
libs=$PWD/build/libs

# fetch name url checksum
fetch() {
    curl -sSfL "$2" -o "$libs/src/$1.tar"
    echo "$3  $libs/src/$1.tar" | shasum -a 256 -c - > /dev/null || { echo "$1 is not what it should be" >&2; exit 1; }
    tar xf "$libs/src/$1.tar" -C "$libs/src/$1" --strip-components 1
    cp "$libs/src/$1/COPYING" "$libs/$1-COPYING"
}
fetch rtlsdr "https://github.com/steve-m/librtlsdr/archive/refs/tags/v$rtlsdr.tar.gz" $rtlsdr_sum
fetch libusb "https://github.com/libusb/libusb/releases/download/v$libusb/libusb-$libusb.tar.bz2" $libusb_sum

here=@executable_path/../Frameworks
flags="-O2 -w -arch arm64 -arch x86_64 -mmacosx-version-min=$target -dynamiclib -Wl,-headerpad_max_install_names"
usb=$libs/src/libusb
# shellcheck disable=SC2086 # flags is several words
(cd "$usb/libusb" && xcrun clang $flags -fvisibility=hidden -I"$usb/Xcode" -I. -Ios \
    core.c descriptor.c hotplug.c io.c strerror.c sync.c os/darwin_usb.c os/events_posix.c os/threads_posix.c \
    -framework CoreFoundation -framework IOKit -framework Security -lobjc \
    -install_name "$here/libusb-1.0.0.dylib" -o "$libs/libusb-1.0.0.dylib")
rtl=$libs/src/rtlsdr
# shellcheck disable=SC2086
(cd "$rtl/src" && xcrun clang $flags -fvisibility=hidden -Drtlsdr_EXPORTS -I"$rtl/include" -I"$usb/libusb" \
    librtlsdr.c tuner_e4k.c tuner_fc0012.c tuner_fc0013.c tuner_fc2580.c tuner_r82xx.c "$libs/libusb-1.0.0.dylib" \
    -install_name "$here/librtlsdr.0.dylib" -o "$libs/librtlsdr.0.dylib")
echo "$made" > build/libs/made
