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
