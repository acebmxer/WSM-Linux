# Source of truth: packaging/native/wsml.spec in https://github.com/akitaonrails/WSM-Linux
# Rendered and built by packaging/build-packages.sh, which fills in @VERSION@, @MIN_GLIBC@ and
# @DEPENDS@ and passes the staged file tree as %{stage}. The package holds a release AppImage;
# nothing is compiled here.

# The AppImage is an ELF file with a squashfs image appended. Stripping, debug-info extraction
# and build-id links would corrupt or rename it, and its own libraries are not the system's.
%global debug_package %{nil}
%global __strip /bin/true
%global __os_install_post %{nil}
%global _build_id_links none
%global source_date_epoch_from_changelog 0
AutoReqProv: no

Name:           wsml
Version:        @VERSION@
Release:        1
Summary:        Subsystem for macOS on Linux: run Mac apps in their own Wayland windows
License:        Apache-2.0
URL:            https://github.com/akitaonrails/WSM-Linux
ExclusiveArch:  x86_64
Requires:       glibc >= @MIN_GLIBC@
@DEPENDS@

%description
WSML runs macOS apps in their own Wayland windows on Linux, in a KVM virtual machine with
GPU acceleration through Vulkan. This package installs the release AppImage under /opt/wsml
with a wsml command, an application menu entry and an icon.

%install
mkdir -p %{buildroot}
cp -a %{stage}/. %{buildroot}/

%files
%license /usr/share/licenses/wsml/LICENSE
%license /usr/share/licenses/wsml/NOTICE
/opt/wsml
/usr/bin/wsml
/usr/share/applications/wsml.desktop
/usr/share/icons/hicolor/256x256/apps/wsml.png
