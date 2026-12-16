MEOW ?= meow

.PHONY: all test fat deb ipa clean
all: deb
test:
	$(MAKE) -C tests test
fat:
	$(MEOW) build app-bundle
deb:
	$(MEOW) build deb
ipa:
	$(MEOW) build ipa
clean:
	$(MEOW) clean
