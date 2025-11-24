#!/bin/bash

echo "[UPGRADE] Upgrading the Live Predictor and Dashboard for proper integration."

# --- Part 1: Upgrade the Live Predictor (Phase 3) to save its output ---
echo "[UPGRADE] Modifying 'live_predictor.py' to save its prediction to a file..."
cat > industrial_iot/phase3/live_predictor.py << EOL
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
            
            print(f"\\n--- {datetime.now().strftime('%Y-%m-%d %H:%M:%S')} ---")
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
            
            print(f"\\n>>> PREDICTION: The estimated Remaining Useful Life is {prediction:.2f} hours.")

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
        print("\\n[Predictor] Stopping.")
EOL

# --- Part 2: Regenerate the Dashboard (Phase 4) to read the prediction file ---
echo "[UPGRADE] Regenerating 'live_dashboard.py' to read from the prediction file..."
cat > industrial_iot/phase4/live_dashboard.py << EOL
import dash
from dash import dcc, html
from dash.dependencies import Input, Output
import plotly.express as px
import pandas as pd

# Define the file paths
DATA_LOG_FILENAME = 'live_sensor_data.csv'
PREDICTION_FILENAME = 'latest_prediction.txt'

app = dash.Dash(__name__)

app.layout = html.Div(style={'backgroundColor': '#111111', 'color': '#FFFFFF', 'fontFamily': 'Arial, sans-serif'}, children=[
    html.H1(
        children='Live Industrial Equipment Dashboard',
        style={'textAlign': 'center', 'padding': '20px'}
    ),

    html.Div(id='latest-prediction-output', style={
        'textAlign': 'center',
        'fontSize': '24px',
        'padding': '20px',
    }),
    
    dcc.Graph(id='live-sensor-graph'),

    # Interval component to trigger updates every 5 seconds
    dcc.Interval(
        id='interval-component',
        interval=5 * 1000,
        n_intervals=0
    )
])

@app.callback(
    [Output('live-sensor-graph', 'figure'),
     Output('latest-prediction-output', 'children')],
    [Input('interval-component', 'n_intervals')]
)
def update_dashboard(n):
    # --- Part 1: Update the Live Sensor Graph (Same as before) ---
    try:
        df = pd.read_csv(DATA_LOG_FILENAME)
        df['timestamp'] = pd.to_datetime(df['timestamp'])
        fig = px.line(df, x='timestamp', y='vibration', title='Live Vibration Sensor Data')
        fig.update_layout(
            plot_bgcolor='#222222',
            paper_bgcolor='#111111',
            font_color='#FFFFFF',
            xaxis=dict(gridcolor='#444444'),
            yaxis=dict(gridcolor='#444444')
        )
    except (FileNotFoundError, pd.errors.EmptyDataError):
        fig = px.line(title='Live Vibration Sensor Data (Waiting for data...)')
        fig.update_layout(plot_bgcolor='#222222', paper_bgcolor='#111111', font_color='#FFFFFF')

    # --- Part 2: Read the Latest Prediction from the File ---
    prediction_text = "Prediction: Waiting for predictor..."
    prediction_color = '#FFFFFF' # Default color is white
    
    try:
        with open(PREDICTION_FILENAME, 'r') as f:
            prediction_value = float(f.read())
        
        prediction_text = f"Predicted Remaining Useful Life: {prediction_value:.2f} hours"

        # Change color based on the prediction value for visual warning
        if prediction_value < 50:
            prediction_color = '#FF5733' # Red
        elif prediction_value < 100:
            prediction_color = '#FFC300' # Yellow
        else:
            prediction_color = '#66FF66' # Green

    except (FileNotFoundError, ValueError):
        # This will happen if the predictor hasn't run yet or the file is empty
        pass
    except Exception as e:
        prediction_text = f"Error reading prediction: {e}"

    prediction_element = html.H2(prediction_text, style={'color': prediction_color})

    return fig, prediction_element


if __name__ == '__main__':
    print("[Dashboard] Starting the web server...")
    print("[Dashboard] Access it at http://127.0.0.1:8050")
    # Corrected run command for newer Dash versions
    app.run(debug=True)

EOL

echo ""
echo "--- ✅ UPGRADE COMPLETE ---"
echo "The system has been reconfigured for correct data flow."
echo "Please follow the final instructions to run the fully integrated system."


