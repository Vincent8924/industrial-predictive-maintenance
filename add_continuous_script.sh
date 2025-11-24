#!/bin/bash

echo "[INFO] This script will add the 'continuous_prediction.py' file to your Phase 3 folder."

# Define the path for the new script
FILE_PATH="industrial_iot/phase3/continuous_prediction.py"

# Use a HEREDOC to write the Python code into the new file
cat > "$FILE_PATH" << EOL
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
import time
import random

class PredictiveModel:
    def __init__(self, historical_data):
        self.historical_data = historical_data
        self.model = RandomForestRegressor(n_estimators=100, random_state=42)

    def train_model(self):
        """Preprocess data and train the predictive maintenance model once."""
        X = self.historical_data[["vibration", "temperature", "current"]]
        y = self.historical_data["remaining_useful_life"]
        self.model.fit(X, y)
        print("--- Model has been trained successfully. Starting continuous prediction. ---")
        print("Press Ctrl+C to stop.")

    def predict_maintenance(self, current_data):
        """Predict equipment maintenance needs based on current data."""
        df = pd.DataFrame([current_data], columns=['vibration', 'temperature', 'current'])
        return self.model.predict(df)[0]

if __name__ == '__main__':
    # --- Step 1: Prepare and Train the Model (Happens only ONCE) ---
    # Sample historical data for demonstration
    data = {
        'vibration': [5.1, 6.2, 7.3, 5.5, 6.8, 7.9, 5.2, 6.5, 7.1, 5.8],
        'temperature': [70, 75, 80, 72, 78, 85, 71, 76, 82, 74],
        'current': [1.2, 1.3, 1.4, 1.25, 1.35, 1.45, 1.22, 1.33, 1.42, 1.28],
        'remaining_useful_life': [100, 90, 80, 95, 85, 75, 98, 88, 78, 92]
    }
    df = pd.DataFrame(data)
    
    model = PredictiveModel(df)
    model.train_model()

    # --- Step 2: Start the Continuous Prediction Loop ---
    try:
        while True:
            # Simulate new, live sensor data
            new_data = {
                'vibration': round(random.uniform(5.0, 8.0), 2),
                'temperature': round(random.uniform(70.0, 90.0), 2),
                'current': round(random.uniform(1.1, 1.6), 2)
            }
            
            # Make a prediction using the trained model
            prediction = model.predict_maintenance(new_data)
            
            # Print the live prediction
            print(f"\\nLive Data: {new_data}")
            print(f"--> Predicted Remaining Useful Life: {prediction:.2f} hours")
            
            # Wait for the specified interval before the next prediction
            # We use 5 seconds for this demo. For 5 minutes, use 300 seconds.
            time.sleep(5) 

    except KeyboardInterrupt:
        print("\\n--- Continuous prediction stopped. Exiting. ---")
EOL

# Check if the file was created and provide instructions
if [ -f "$FILE_PATH" ]; then
    echo ""
    echo "--- ✅ Success! ---"
    echo "The file 'continuous_prediction.py' has been created in 'industrial_iot/phase3/'."
    echo ""
    echo "--- HOW TO RUN IT ---"
    echo "1. Make sure your virtual environment is active: source venv/bin/activate"
    echo "2. Run the script with the command:"
    echo "   python industrial_iot/phase3/continuous_prediction.py"
    echo ""
    echo "--- TO CHANGE THE INTERVAL ---"
    echo "The script is currently set to predict every 5 seconds for demonstration."
    echo "To change it to 5 minutes, edit the file and change the last line from:"
    echo "   time.sleep(5)"
    echo "to:"
    echo "   time.sleep(300)"
else
    echo "[ERROR] Failed to create the file. Please check permissions."
fi
