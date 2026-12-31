import json
import os
import random
import signal
import socket
from threading import Event
import tempfile
from datetime import datetime, timezone
from pathlib import Path

import paho.mqtt.client as mqtt

TOPIC = "entrepot/zoneA/capteur-01/mesures"
source = socket.gethostname()
client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id="sim-" + source)
client.reconnect_delay_set(1, 15)
client.connect_async(os.getenv("MQTT_HOST", "localhost"), 1883)
stopping = Event()
signal.signal(signal.SIGTERM, lambda *_: stopping.set())
client.loop_start()
try:
    while not stopping.is_set():
        if not client.is_connected():
            stopping.wait(1)
            continue
        data = {
            "temperature": round(random.uniform(20, 35), 2),
            "humidite": round(random.uniform(40, 80), 2),
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "source": source,
        }
        message = json.dumps(data)
        receipt = client.publish(TOPIC, message, qos=1, retain=True)
        receipt.wait_for_publish(timeout=15)
        if receipt.is_published():
            (Path(tempfile.gettempdir()) / "pub").touch()
            print(message, flush=True)
        stopping.wait(5)
except KeyboardInterrupt:
    pass
finally:
    client.disconnect()
    client.loop_stop()
