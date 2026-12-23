#!/bin/sh
# Usage: PGHOST=... PGPORT=... PGUSER=postgres sh tests/run.sh   (local Postgres only)
set -e; cd "$(dirname "$0")/.."
psql -q -d postgres -c 'drop database if exists hanora_test' -c 'create database hanora_test'
for f in tests/stub.sql migrations/*.sql tests/test.sql tests/partners.sql tests/guest.sql; do psql -d hanora_test -qAt -v ON_ERROR_STOP=1 -f $f; done
