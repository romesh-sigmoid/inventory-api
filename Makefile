.PHONY: setup dev test build start migrate clean

setup:
	npm install

dev:
	npm run dev

test:
	npm test

build:
	npm run build

start: build
	npm start

migrate: build
	npm run migrate

clean:
	rm -rf dist node_modules
