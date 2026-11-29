#!/usr/bin/env python3
"""Container healthcheck: succeed as soon as the qBittorrent WebUI answers."""

import os
import sys
import urllib.error
import urllib.request

url = "http://127.0.0.1:%s/" % os.environ.get("WEBUI_PORT", "8080")

try:
    urllib.request.urlopen(url, timeout=5)
except urllib.error.HTTPError:
    # qBittorrent answers 401 on "/" until the client is authenticated;
    # any HTTP response means the WebUI is up.
    pass
except Exception:
    sys.exit(1)
