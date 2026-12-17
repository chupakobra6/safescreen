.PHONY: check
check:
	npm exec --yes --prefer-offline --package="node@$$(cat .node-version)" --package="$$(node -p "require('./package.json').packageManager")" -- npm run check
