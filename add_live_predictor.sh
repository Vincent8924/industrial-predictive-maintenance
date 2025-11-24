#!/bin/bash

echo "[INFO] This script will add the 'live_predictor.py' file to your Phase 3 folder."
echo "[INFO] This new script will listen for LIVE data from Phase 1 and make predictions."

# Define the path for the new script
FILE_PATH="industrial_iot/phase3/live_predictor.py"

# Use a HEREDOC to write the Python code into the new file
cat > "$FILE_PATH" << EOL
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
import paho.mqtt.client as mqtt
import json

class PredictiveModel:
    """ A class to handle the training and prediction logic of the ML model. """
    def __init__(self, historical_data):
        self.historical_data = historical_data
        self.model = RandomForestRegressor(n_estimators=100, random_state=42)

    def train_model(self):
        """ Preprocess data and train the model once. This is a one-time setup cost. """
        print("[Predictor] Training the predictive model on historical data...")
        # Use all four features for training
        X = self.historical_data[["vibration", "temperature", "current", "pressure"]]
        y = self.historical_data["remaining_useful_life"]
        self.model.fit(X, y)
        print("[Predictor] Model training complete.")

    def predict_maintenance(self, current_data):
        """ Predict equipment maintenance needs based on a single set of current data. """
        # Ensure the columns are in the correct order for the model
        df = pd.DataFrame([current_data], columns=['vibration', 'temperature', 'current', 'pressure'])
        return self.model.predict(df)[0]

class Predictor:
    """ A class to manage the MQTT connection and run predictions on live data. """
    def __init__(self, mqtt_broker, model):
        self.client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION1, "live-predictor-client")
        self.client.on_message = self.on_message
        self.client.on_connect = self.on_connect
        self.mqtt_broker = mqtt_broker
        self.predictive_model = model

    def on_connect(self, client, userdata, flags, rc):
        if rc == 0:
            print("[Predictor] Successfully connected to MQTT Broker.")
            # Subscribe to the topic where the IoT device publishes data
            self.client.subscribe("equipment/sensor/+/data")
            print("[Predictor] Subscribed to topic and waiting for live data...")
        else:
            print(f"[Predictor] Failed to connect, return code {rc}\\n")

    def on_message(self, client, userdata, message):
        """ This function is called every time a new message is received. """
        print("\\n-----------------------------------")
        print(f"[Predictor] Live data received on topic: {message.topic}")
        
        # Decode the message payload from bytes to a string, then parse the JSON
        live_data = json.loads(message.payload.decode())
        print(f"[Predictor] Parsed Data: {live_data}")
        
        # Use the trained model to make a prediction on the live data
        prediction = self.predictive_model.predict_maintenance(live_data)
        
        print(f"--> PREDICTION: Remaining Useful Life is {prediction:.2f} hours.")
        print("-----------------------------------")

    def start(self):
        """ Connect to the broker and start the listening loop. """
        self.client.connect(self.mqtt_broker)
        self.client.loop_forever() # This blocks the script and waits for messages

if __name__ == '__main__':
    # --- Step 1: Prepare and Train the Model (Happens only ONCE at startup) ---
    historical_data = {
        'vibration': [5.1, 6.2, 7.3, 5.5, 6.8, 7.9, 5.2, 6.5, 7.1, 5.8],
        'temperature': [70, 75, 80, 72, 78, 85, 71, 76, 82, 74],
        'current': [1.2, 1.3, 1.4, 1.25, 1.35, 1.45, 1.22, 1.33, 1.42, 1.28],
        'pressure': [29, 30, 31, 29.5, 30.5, 31.5, 29.2, 30.3, 31.2, 30.8],
        'remaining_useful_life': [100, 90, 80, 95, 85, 75, 98, 88, 78, 92]
    }
    df = pd.DataFrame(historical_data)
    
    # Create and train the model object
    model = PredictiveModel(df)
    model.train_model()

    # --- Step 2: Start the Live Predictor ---
    # Create the predictor object, passing the trained model to it
    live_predictor = Predictor("broker.hivemq.com", model)
    # Start listening for live data from the IoT network
    live_predictor.start()
EOL

echo ""
echo "--- ✅ Success! ---"
echo "The file 'live_predictor.py' has been created in 'industrial_iot/phase3/'."
echo ""
echo "--- HOW TO RUN THE FULLY INTEGRATED SYSTEM ---"
echo "You now need to run THREE scripts in THREE separate terminals."
echo ""
echo "IN TERMINAL 1 (The IoT Device):"
echo "1. source venv/bin/activate"
echo "2. python industrial_iot/phase1/iot_network.py"
echo ""
echo "IN TERMINAL 2 (The Edge Processor):"
echo "1. source venv/bin/activate"
echo "2. python industrial_iot/phase2/edge_processor.py"
echo ""
echo "IN TERMINAL 3 (The Live Predictor):"
echo "1. source venv/bin/activate"
echo "2. python industrial_iot/phase3/live_predictor.py"
echo ""
