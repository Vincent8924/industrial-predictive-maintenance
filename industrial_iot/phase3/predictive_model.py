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
