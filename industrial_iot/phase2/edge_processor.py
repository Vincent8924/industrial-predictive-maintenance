import paho.mqtt.client as mqtt
import json
import numpy as np

class EdgeProcessor:
    def __init__(self, mqtt_broker):
        self.client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION1, "edge-processor-client")
        self.client.on_message = self.on_message
        self.client.on_connect = self.on_connect
        self.mqtt_broker = mqtt_broker

    def on_connect(self, client, userdata, flags, rc):
        if rc == 0:
            print("Edge Processor connected to MQTT Broker!")
            self.client.subscribe("equipment/sensor/+/data")
            print("Subscribed to topic: equipment/sensor/+/data")
        else:
            print(f"Failed to connect, return code {rc}\n")

    def on_message(self, client, userdata, message):
        """Callback function for handling incoming messages"""
        print(f"\nMessage received on topic {message.topic}")
        data = json.loads(message.payload.decode())
        self.process_data(data)

    def process_data(self, sensor_data):
        """Process sensor data at the edge"""
        input_data = np.array([list(sensor_data.values())], dtype=np.float32)
        # In a real scenario, this is where you'd run your ML model
        print(f"Processing data: {sensor_data}")
        print(f"Converted to numpy array for model input: {input_data}")

    def start(self):
        print(f"Connecting Edge Processor to {self.mqtt_broker}...")
        self.client.connect(self.mqtt_broker)
        self.client.loop_forever()

if __name__ == '__main__':
    edge_proc = EdgeProcessor("broker.hivemq.com")
    edge_proc.start()
