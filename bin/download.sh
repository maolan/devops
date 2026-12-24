#!/bin/sh

BIN_DIR=$(dirname ${0})
REPOS="asio baseview clap doc editor engine generate llama lv2 maolan mixosc pitch player plugin-host plugin-protocol plugins site trainer vespa vocal widgets"

cd "${BIN_DIR}/.."
for repo in ${REPOS}; do
  git clone "https://github.com/maolan/${repo}"
done
