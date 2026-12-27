#!/usr/bin/env bash

set -u
set -e
set -o pipefail

rm -rf ~/.config/evolution || true
rm -rf ~/.local/share/evolution || true

systemctl --user stop evolution-addressbook-factory.service
systemctl --user stop evolution-calendar-factory.service
systemctl --user stop evolution-source-registry.service
systemctl --user daemon-reload

echo "Apply evolution configs, press enter:"
read -r

gabyx secret apply-evolution --force

find ~/.config/evolution/sources -type f -name "*.source" -print0 |
    xargs -0 -I {} sed -i -E "s@NeedsInitialSetup=false@NeedsInitialSetup=true@" {}

echo "Restart dbus-broker (logout), press enter:"
read -r
systemctl --user restart dbus-broker
