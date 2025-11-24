import paho.mqtt.client as mqtt
import json
import time
import random

class IoTNetwork:
    def __init__(self, mqtt_broker):
        self.mqtt_broker = mqtt_broker
        self.client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION1, "iot-device-simulator")

    def connect(self):
        """Connect to MQTT broker"""
        print(f"Connecting to MQTT Broker at {self.mqtt_broker}...")
        self.client.connect(self.mqtt_broker)
        print("Successfully connected.")

    def publish_data(self, topic, data):
        """Publish data to a topic"""
        self.client.publish(topic, json.dumps(data))

if __name__ == '__main__':
    iot_sim = IoTNetwork("broker.hivemq.com")
    iot_sim.connect()
    while True:
        # Simulate slightly varying sensor data
        sensor_data = {
            "vibration": round(random.uniform(5.0, 7.5), 2),
            "temperature": round(random.uniform(70.0, 85.0), 2),
            "current": round(random.uniform(1.1, 1.5), 2),
            "pressure": round(random.uniform(28.0, 32.0), 2)
        }
        iot_sim.publish_data("equipment/sensor/1/data", sensor_data)
        print(f"Published data: {sensor_data}")
        time.sleep(5)
