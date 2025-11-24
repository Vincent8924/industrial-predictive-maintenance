import paho.mqtt.client as mqtt
import json
import csv
import os
from datetime import datetime

class DataLogger:
    def __init__(self, mqtt_broker, log_file='live_sensor_data.csv'):
        self.client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION1, "data-logger-client")
        self.client.on_message = self.on_message
        self.client.on_connect = self.on_connect
        self.mqtt_broker = mqtt_broker
        
        self.log_file = log_file
        file_exists = os.path.isfile(self.log_file)
        # 'w' mode will overwrite the file each time the logger starts, ensuring a fresh log
        self.csv_file = open(self.log_file, 'w', newline='')
        self.fieldnames = ['timestamp', 'vibration', 'temperature', 'current', 'pressure']
        self.writer = csv.DictWriter(self.csv_file, fieldnames=self.fieldnames)
        self.writer.writeheader()
        self.csv_file.flush()
        print(f"[Logger] Ready to log live data to {self.log_file}")

    def on_connect(self, client, userdata, flags, rc):
        if rc == 0:
            print("[Logger] Connected to MQTT Broker and waiting for data.")
            self.client.subscribe("equipment/sensor/+/data")
        else:
            print(f"[Logger] Failed to connect, return code {rc}\n")

    def on_message(self, client, userdata, message):
        data = json.loads(message.payload.decode())
        data['timestamp'] = datetime.now().isoformat()
        print(f"Logging: {data}")
        self.writer.writerow(data)
        self.csv_file.flush()

    def start(self):
        self.client.connect(self.mqtt_broker)
        self.client.loop_forever()

if __name__ == '__main__':
    logger = DataLogger("broker.hivemq.com")
    try:
        logger.start()
    except KeyboardInterrupt:
        print("\n[Logger] Stopping. Closing log file.")
        logger.csv_file.close()
