#!/bin/bash
# Code - OSS in the look of the theme: the start script of the package as it is, with code.cjs loaded first.
hook=$(dirname "$(realpath "$0")")/code.cjs
exec bash -c "$(sed "s|/usr/lib/code/code\.mjs|--require \"$hook\" &|" /usr/bin/code-oss)" code-oss "$@"
