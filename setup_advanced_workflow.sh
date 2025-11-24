#!/bin/bash

echo "[SETUP] Creating a realistic ML workflow with data logging, training, and live prediction."

# --- Part 1: Generate the Historical Training Data ---
echo "[SETUP] Generating 'historical_training_data.csv' for the model..."
cat > historical_training_data.csv << EOL
vibration,temperature,current,pressure,remaining_useful_life
2.1,65.2,1.01,28.1,200
2.3,66.1,1.03,28.3,195
2.5,67.5,1.05,28.5,190
2.8,68.9,1.08,28.9,185
3.1,70.1,1.11,29.3,180
3.5,72.3,1.15,29.8,170
4.0,75.0,1.20,30.5,160
4.4,76.8,1.24,31.1,150
4.9,78.9,1.29,31.8,140
5.3,80.4,1.33,32.4,125
5.8,82.1,1.38,33.0,110
6.2,83.5,1.42,33.5,100
6.7,85.2,1.47,34.1,85
7.1,86.6,1.51,34.6,70
7.6,88.1,1.56,35.2,50
8.0,89.4,1.60,35.7,35
8.5,91.2,1.65,36.3,20
9.1,93.3,1.71,37.0,5
EOL

# --- Part 2: Create the Dedicated Data Logger (Phase 2) ---
echo "[SETUP] Creating the dedicated data logger: 'data_logger.py'..."
cat > industrial_iot/phase2/data_logger.py << EOL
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
            print(f"[Logger] Failed to connect, return code {rc}\\n")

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
        print("\\n[Logger] Stopping. Closing log file.")
        logger.csv_file.close()
EOL

# --- Part 3: Create the Model Trainer (Phase 3, Part 1) ---
echo "[SETUP] Creating the model trainer: 'train_model.py'..."
cat > industrial_iot/phase3/train_model.py << EOL
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
import joblib

def train():
    print("[Trainer] Starting model training process...")
    # Load the historical dataset
    try:
        data = pd.read_csv('historical_training_data.csv')
        print(f"[Trainer] Successfully loaded {len(data)} records from historical data.")
    except FileNotFoundError:
        print("[Trainer] ERROR: 'historical_training_data.csv' not found. Please run the setup script.")
        return

    # Define features (X) and target (y)
    features = ['vibration', 'temperature', 'current', 'pressure']
    target = 'remaining_useful_life'
    X = data[features]
    y = data[target]

    # Initialize and train the model
    model = RandomForestRegressor(n_estimators=100, random_state=42)
    print("[Trainer] Training the RandomForestRegressor model...")
    model.fit(X, y)
    print("[Trainer] Model training complete.")

    # Save the trained model to a file
    model_filename = 'predictive_model.joblib'
    joblib.dump(model, model_filename)
    print(f"[Trainer] Model has been saved to '{model_filename}'.")

if __name__ == '__main__':
    train()
EOL

# --- Part 4: Create the Live Predictor (Phase 3, Part 2) ---
echo "[SETUP] Creating the live predictor: 'live_predictor.py'..."
cat > industrial_iot/phase3/live_predictor.py << EOL
import pandas as pd
import joblib
import time
from datetime import datetime, timedelta

def predict_continuously(model, data_file='live_sensor_data.csv'):
    print("[Predictor] Live prediction service started. Will predict every 30 seconds.")
    print("Press Ctrl+C to stop.")
    while True:
        try:
            # Wait for 30 seconds before making the next prediction
            time.sleep(30)
            
            print(f"\\n--- {datetime.now().strftime('%Y-%m-%d %H:%M:%S')} ---")
            print("[Predictor] Waking up to make a new prediction...")

            # Read the entire live data log
            live_data = pd.read_csv(data_file)
            
            # Convert timestamp column to datetime objects for comparison
            live_data['timestamp'] = pd.to_datetime(live_data['timestamp'])

            # Define the 30-second window
            thirty_seconds_ago = datetime.now() - timedelta(seconds=30)
            
            # Filter data to get only records from the last 30 seconds
            recent_data = live_data[live_data['timestamp'] > thirty_seconds_ago]

            if recent_data.empty:
                print("[Predictor] No new data in the last 30 seconds. Waiting...")
                continue
            
            print(f"[Predictor] Found {len(recent_data)} new data points to analyze.")

            # Aggregate the recent data by calculating the average of each sensor reading
            # This creates a single summary row of the machine's state over the last 30s
            aggregated_data = recent_data[['vibration', 'temperature', 'current', 'pressure']].mean().to_frame().T
            print("[Predictor] Aggregated Sensor Averages:")
            print(aggregated_data)

            # Use the loaded model to make a prediction on the aggregated data
            prediction = model.predict(aggregated_data)[0]
            
            print(f"\\n>>> PREDICTION: The estimated Remaining Useful Life is {prediction:.2f} hours.")

        except FileNotFoundError:
            print(f"[Predictor] Waiting for '{data_file}' to be created by the logger...")
        except pd.errors.EmptyDataError:
            print("[Predictor] Live data file is empty. Waiting for data...")
        except Exception as e:
            print(f"[Predictor] An error occurred: {e}")

if __name__ == '__main__':
    model_filename = 'predictive_model.joblib'
    try:
        # Load the pre-trained model from the file
        print(f"[Predictor] Loading pre-trained model from '{model_filename}'...")
        loaded_model = joblib.load(model_filename)
        print("[Predictor] Model loaded successfully.")
        predict_continuously(loaded_model)
    except FileNotFoundError:
        print(f"[Predictor] ERROR: Model file '{model_filename}' not found.")
        print("[Predictor] Please run 'python industrial_iot/phase3/train_model.py' first!")
    except KeyboardInterrupt:
        print("\\n[Predictor] Stopping.")
EOL

echo ""
echo "--- ✅ MASTER SETUP COMPLETE ---"
echo "All necessary files and data have been created."
echo "Please follow the new 'How to Run' instructions below."```

3.  Save and exit the editor (`Ctrl+X`, `Y`, `Enter`).
4.  Make the script executable and run it:
    ```bash
    chmod +x setup_advanced_workflow.sh
    ./setup_advanced_workflow.sh
    ```

---

### Step 2: The New "How to Run" Guide

Your workflow now has a clear, logical sequence.

#### **Action 1: Train Your Model (One-Time Action)**

Before you can predict anything, you must train your model using the historical data.

1.  Activate your environment:
    ```bash
    source venv/bin/activate
    ```
2.  Run the training script:
    ```bash
    python industrial_iot/phase3/train_model.py
    ```
    You will see it load the data, train the model, and save it to a file named `predictive_model.joblib`. You only need to do this once.

#### **Action 2: Start the Live System (Three Terminals)**

Now you will start the live data pipeline and the predictor that uses the model you just saved.

1.  **In Terminal 1 - Start the Data Logger:**
    This will listen for data and create/overwrite `live_sensor_data.csv`.
    ```bash
    source venv/bin/activate
    python industrial_iot/phase2/data_logger.py
    ```

2.  **In Terminal 2 - Start the IoT Device:**
    This will generate the live sensor data for the logger.
    ```bash
    source venv/bin/activate
    python industrial_iot/phase1/iot_network.py
    ```

3.  **In Terminal 3 - Start the Live Predictor:**
    This will wake up every 30 seconds, read the data logged by Terminal 1, and make a prediction.
    ```bash
    source venv/bin/activate
    python industrial_iot/phase3/live_predictor.py
    ```

Let the system run for a minute. You will see the logger saving data, and every 30 seconds, the predictor will wake up, analyze the new data, and print its prediction for the equipment's remaining useful life. You have now built a complete and realistic end-to-end predictive maintenance system.
