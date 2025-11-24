import pandas as pd
import joblib
import time
from datetime import datetime, timedelta

def predict_continuously(model, data_file='live_sensor_data.csv', prediction_file='latest_prediction.txt'):
    print("[Predictor] Live prediction service started. Will predict every 30 seconds.")
    print("Press Ctrl+C to stop.")
    while True:
        try:
            # Wait for 30 seconds before making the next prediction
            time.sleep(30)
            
            print(f"\n--- {datetime.now().strftime('%Y-%m-%d %H:%M:%S')} ---")
            print("[Predictor] Waking up to make a new prediction...")

            live_data = pd.read_csv(data_file)
            live_data['timestamp'] = pd.to_datetime(live_data['timestamp'])
            thirty_seconds_ago = datetime.now() - timedelta(seconds=30)
            recent_data = live_data[live_data['timestamp'] > thirty_seconds_ago]

            if recent_data.empty:
                print("[Predictor] No new data in the last 30 seconds. Waiting...")
                continue
            
            print(f"[Predictor] Found {len(recent_data)} new data points to analyze.")
            aggregated_data = recent_data[['vibration', 'temperature', 'current', 'pressure']].mean().to_frame().T
            print("[Predictor] Aggregated Sensor Averages:")
            print(aggregated_data)

            prediction = model.predict(aggregated_data)[0]
            
            print(f"\n>>> PREDICTION: The estimated Remaining Useful Life is {prediction:.2f} hours.")

            # --- NEW FEATURE: Save the prediction to a file for the dashboard ---
            with open(prediction_file, 'w') as f:
                f.write(f"{prediction:.2f}")
            print(f"[Predictor] Successfully saved prediction to '{prediction_file}'.")

        except FileNotFoundError:
            print(f"[Predictor] Waiting for '{data_file}' to be created by the logger...")
        except pd.errors.EmptyDataError:
            print("[Predictor] Live data file is empty. Waiting for data...")
        except Exception as e:
            print(f"[Predictor] An error occurred: {e}")

if __name__ == '__main__':
    model_filename = 'predictive_model.joblib'
    try:
        print(f"[Predictor] Loading pre-trained model from '{model_filename}'...")
        loaded_model = joblib.load(model_filename)
        print("[Predictor] Model loaded successfully.")
        predict_continuously(loaded_model)
    except FileNotFoundError:
        print(f"[Predictor] ERROR: Model file '{model_filename}' not found. Please run trainer first!")
    except KeyboardInterrupt:
        print("\n[Predictor] Stopping.")
