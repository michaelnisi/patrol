.PHONY: build test server-build server-test server-test-linux server-image server-deploy server-places install-hooks

build:
	cd Core && swift build

test:
	cd Core && swift test

server-build:
	cd Server && swift build

server-test:
	cd Server && swift test

server-test-linux:
	docker run --rm \
		-v "$(CURDIR)":/work \
		-v patrol-server-linux-build:/work/Server/.build \
		-w /work/Server \
		swift:6.2 swift test

server-image:
	docker build -f Server/Dockerfile -t patrol-server .

server-deploy:
	fly deploy . --config Server/fly.toml --dockerfile Server/Dockerfile --ha=false

server-places:
	curl -fsS https://patrol.michaelnisi.com/places | python3 -I scripts/server-places.py > Core/Sources/PatrolServer/Places.generated.swift
	swift format --in-place --configuration .swift-format Core/Sources/PatrolServer/Places.generated.swift

install-hooks:
	cp scripts/hooks/pre-commit .git/hooks/pre-commit
	chmod +x .git/hooks/pre-commit
