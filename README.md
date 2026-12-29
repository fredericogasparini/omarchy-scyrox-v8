# Scyrox V8 for Omarchy

Bar widget with battery, DPI, polling rate and sensor settings of the Scyrox V8 mouse.
Protocol: [azais-corentin/scyrox](https://github.com/azais-corentin/scyrox).

## Install

```bash
omarchy plugin add https://github.com/fredericogasparini/omarchy-scyrox-v8.git --enable
sudo cp ~/.config/omarchy/plugins/fred.scyrox-v8/70-scyrox.rules /etc/udev/rules.d/
sudo udevadm control --reload && sudo udevadm trigger
```

Self-check: `./scyrox-ctl selftest`
