APP_SIGNING_ID ?= Developer ID Application: Donald McCaughey
INSTALLER_SIGNING_ID ?= Developer ID Installer: Donald McCaughey
NOTARIZATION_KEYCHAIN_PROFILE ?= Donald McCaughey
TMP ?= $(abspath tmp)

version := 4.1
revision := 1
archs := arm64 x86_64

rev := $(if $(patsubst 1,,$(revision)),-r$(revision),)
tag := v$(version)-r$(revision)
tag-message := A signed and notarized universal installer package for \`lame\` $(version).
tag-title := lame $(version) for macOS rev $(revision)
ver := $(version)$(rev)


.SECONDEXPANSION :


.PHONY : signed-package
signed-package : $(TMP)/lame-$(ver)-unnotarized.pkg


.PHONY : notarize
notarize : lame-$(ver).pkg


.PHONY : clean
clean :
	-rm -f lame-*.pkg
	-rm -rf $(TMP)


.PHONY : check
check : $(TMP)/checked-package.stamp.txt


.PHONY : release
release : $(TMP)/released.stamp.txt


.PHONY : lame
lame : $(TMP)/lame.pkg


##### compilation flags ##########

arch_flags = $(patsubst %,-arch %,$(archs))

CFLAGS += $(arch_flags)


##### lame ##########

lame_configure_options := \
		--disable-dynamic-frontends \
		--enable-year2038

lame_sources := $(shell find lame -type f \! -name .DS_Store)

$(TMP)/lame-installed.stamp.txt : \
		$(TMP)/lame/build/frontend/lame \
		| $(TMP)/lame/install
	cd $(TMP)/lame/build && $(MAKE) DESTDIR=$(TMP)/lame/install install
	date > $@

$(TMP)/lame/build/frontend/lame : $(TMP)/lame/build/config.status $(lame_sources)
	cd $(TMP)/lame/build && $(MAKE)

$(TMP)/lame/build/config.status : \
		lame/configure \
		| $$(dir $$@)
	cd $(TMP)/lame/build \
			&& sh $(abspath lame/configure) $(lame_configure_options)


$(TMP)/lame/build \
$(TMP)/lame/install :
	mkdir -p $@


##### pkg ##########

$(TMP)/lame.pkg : $(TMP)/lame/install/usr/local/bin/uninstall-lame
	pkgbuild \
		--root $(TMP)/lame/install \
		--identifier cc.donm.pkg.lame \
		--ownership recommended \
		--version $(version) \
		$@

$(TMP)/lame/install/etc/paths.d/lame.path : lame.path | $$(dir $$@)
	cp $< $@

$(TMP)/lame/install/usr/local/bin/uninstall-lame : \
		uninstall-lame \
		$(TMP)/lame/install/etc/paths.d/lame.path \
		$(TMP)/lame/install/usr/local/bin/lame \
		$(TMP)/lame/install/usr/local/include/lame/lame.h \
		$(TMP)/lame/install/usr/local/lib/libmp3lame.a \
		$(TMP)/lame/install/usr/local/lib/libmp3lame.dylib \
		$(TMP)/lame/install/usr/local/share/man/man1/lame.1 \
		| $$(dir $$@)
	cp uninstall-lame $@
	cd $(TMP)/lame/install && find . -type f \! -name .DS_Store | sort >> $@
	sed -e 's/^\./rm -f /g' -i '' $@
	chmod a+x $@

$(TMP) \
$(TMP)/lame/install/etc/paths.d :
	mkdir -p $@
