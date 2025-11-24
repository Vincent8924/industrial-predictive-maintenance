#!/bin/bash

echo "--- Industrial IoT Project Setup ---"

# --- Step 1: Create a Python Virtual Environment ---
echo "[INFO] Creating Python virtual environment in 'venv'..."
python3 -m venv venv
if [ $? -ne 0 ]; then
    echo "[ERROR] Failed to create virtual environment. Make sure 'python3-venv' is installed."
    echo "Try running: sudo apt install python3-venv"
    exit 1
fi

# --- Step 2: Install required packages into the virtual environment ---
echo "[INFO] Installing required Python libraries into 'venv'..."
./venv/bin/pip install paho-mqtt numpy pandas scikit-learn dash plotly
if [ $? -ne 0 ]; then
    echo "[ERROR] Failed to install Python packages. Check your internet connection or pip configuration."
    exit 1
fi

# --- Step 3: Create project structure and files ---
echo "[INFO] Creating project directory structure and files..."
mkdir -p industrial_iot/phase{1,2,3,4,5}

# Phase 1: IoT Network Simulator
cat > industrial_iot/phase1/iot_network.py << EOL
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
EOL

# Phase 2: Edge Processor
cat > industrial_iot/phase2/edge_processor.py << EOL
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
            print(f"Failed to connect, return code {rc}\\n")

    def on_message(self, client, userdata, message):
        """Callback function for handling incoming messages"""
        print(f"\\nMessage received on topic {message.topic}")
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
EOL

# Phase 3: Predictive Model
cat > industrial_iot/phase3/predictive_model.py << EOL
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
from sklearn.model_selection import train_test_split
from sklearn.metrics import mean_squared_error

class PredictiveModel:
    def __init__(self, historical_data):
        self.historical_data = historical_data
        self.model = RandomForestRegressor(n_estimators=100, random_state=42)

    def preprocess_data(self):
        """Preprocess historical data for training"""
        X = self.historical_data[["vibration", "temperature", "current"]]
        y = self.historical_data["remaining_useful_life"]
        return train_test_split(X, y, test_size=0.2, random_state=42)

    def train_model(self):
        """Train the predictive maintenance model"""
        X_train, X_test, y_train, y_test = self.preprocess_data()
        self.model.fit(X_train, y_train)
        predictions = self.model.predict(X_test)
        mse = mean_squared_error(y_test, predictions)
        print(f"Model trained successfully.")
        return mse

    def predict_maintenance(self, current_data):
        """Predict equipment maintenance needs based on current data"""
        # Ensure the order of columns matches the training data
        df = pd.DataFrame([current_data], columns=['vibration', 'temperature', 'current'])
        return self.model.predict(df)[0]

if __name__ == '__main__':
    # Sample historical data for demonstration
    data = {
        'vibration': [5.1, 6.2, 7.3, 5.5, 6.8, 7.9, 5.2, 6.5, 7.1, 5.8],
        'temperature': [70, 75, 80, 72, 78, 85, 71, 76, 82, 74],
        'current': [1.2, 1.3, 1.4, 1.25, 1.35, 1.45, 1.22, 1.33, 1.42, 1.28],
        'remaining_useful_life': [100, 90, 80, 95, 85, 75, 98, 88, 78, 92]
    }
    df = pd.DataFrame(data)
    
    model = PredictiveModel(df)
    mse = model.train_model()
    print(f"Model Mean Squared Error (MSE): {mse:.2f}")
    
    # Sample new data for prediction
    new_data = {'vibration': 6.5, 'temperature': 77, 'current': 1.35}
    prediction = model.predict_maintenance(new_data)
    print(f"Predicted Remaining Useful Life for new data: {prediction:.2f} hours")
EOL

# Phase 4: Dashboard
cat > industrial_iot/phase4/maintenance_dashboard.py << EOL
import dash
from dash import dcc, html
from dash.dependencies import Input, Output
import plotly.express as px
import pandas as pd
import random

# Initialize some dummy data
time_series = list(range(1, 11))
health_scores = [100 - i * random.uniform(0.5, 1.5) for i in time_series]
df = pd.DataFrame({ "Time": time_series, "Health Score": health_scores })

app = dash.Dash(__name__)

app.layout = html.Div([
    html.H1("Predictive Maintenance Dashboard", style={'textAlign': 'center'}),
    dcc.Graph(id="equipment_health_graph"),
    dcc.Interval(
        id="interval-component",
        interval=5*1000, # in milliseconds (update every 5 seconds)
        n_intervals=0
    )
])

@app.callback(Output("equipment_health_graph", "figure"),
              Input("interval-component", "n_intervals"))
def update_graph_live(n):
    global df
    # Add new data point
    new_time = df['Time'].iloc[-1] + 1
    new_health = df['Health Score'].iloc[-1] - random.uniform(0.5, 2.0)
    
    # Create a new DataFrame for the new row and concatenate
    new_row = pd.DataFrame({'Time': [new_time], 'Health Score': [new_health]})
    df = pd.concat([df, new_row], ignore_index=True)

    # In a real app, you would fetch this data from a database or live stream
    fig = px.line(df, x="Time", y="Health Score", title='Real-Time Equipment Health Score')
    fig.update_layout(yaxis_range=[min(df['Health Score'])-5, 101]) # Dynamic y-axis
    return fig

if __name__ == '__main__':
    app.run_server(debug=True)
EOL

echo ""
echo "--- ✅ Setup Complete! ---"
echo ""
echo "A virtual environment 'venv' has been created and all packages are installed."
echo ""
echo "--- IMPORTANT: HOW TO RUN YOUR PROJECT ---"
echo "Before running any python script, you MUST activate the virtual environment."
echo "Open a new terminal and run:"
echo "source venv/bin/activate"
echo ""
echo "Then, you can run any phase. For example:"
echo "python industrial_iot/phase1/iot_network.py"
echo ""
echo "When you are finished, you can deactivate the environment by simply typing:"
echo "deactivate"
