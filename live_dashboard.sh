# Create the live_dashboard.py file
cat > industrial_iot/phase4/live_dashboard.py << EOL
import dash
from dash import dcc, html
from dash.dependencies import Input, Output
import plotly.express as px
import pandas as pd
import joblib
from datetime import datetime

# --- Load the pre-trained model once at startup ---
MODEL_FILENAME = 'predictive_model.joblib'
DATA_LOG_FILENAME = 'live_sensor_data.csv'
try:
    MODEL = joblib.load(MODEL_FILENAME)
    print(f"[Dashboard] Successfully loaded model from {MODEL_FILENAME}")
except FileNotFoundError:
    print(f"[Dashboard] ERROR: Model file '{MODEL_FILENAME}' not found. Please train the model first.")
    MODEL = None

# --- Initialize the Dash application ---
app = dash.Dash(__name__)

# --- Define the layout of the dashboard ---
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
        interval=5 * 1000,  # in milliseconds (5 seconds)
        n_intervals=0
    )
])

# --- Define the callback to update the dashboard periodically ---
@app.callback(
    [Output('live-sensor-graph', 'figure'),
     Output('latest-prediction-output', 'children')],
    [Input('interval-component', 'n_intervals')]
)
def update_dashboard(n):
    # --- Part 1: Update the Live Sensor Graph ---
    try:
        df = pd.read_csv(DATA_LOG_FILENAME)
        # Convert timestamp for proper plotting
        df['timestamp'] = pd.to_datetime(df['timestamp'])
        # Create a line chart of vibration over time
        fig = px.line(df, x='timestamp', y='vibration', title='Live Vibration Sensor Data')
        # Style the figure for a dark theme
        fig.update_layout(
            plot_bgcolor='#222222',
            paper_bgcolor='#111111',
            font_color='#FFFFFF',
            xaxis=dict(gridcolor='#444444'),
            yaxis=dict(gridcolor='#444444')
        )
    except (FileNotFoundError, pd.errors.EmptyDataError):
        # Create an empty figure if data is not available yet
        fig = px.line(title='Live Vibration Sensor Data (Waiting for data...)')
        fig.update_layout(
            plot_bgcolor='#222222',
            paper_bgcolor='#111111',
            font_color='#FFFFFF'
        )

    # --- Part 2: Update the Latest Prediction ---
    prediction_text = "Prediction: Waiting for data..."
    prediction_color = '#FFFFFF' # Default color is white
    
    if MODEL is not None and 'df' in locals() and not df.empty:
        try:
            # Get the very last row of data from the log
            latest_data = df.tail(1)
            # Define the features the model needs
            features = latest_data[['vibration', 'temperature', 'current', 'pressure']]
            # Make a prediction
            prediction = MODEL.predict(features)[0]
            
            # Format the text to display
            prediction_text = f"Predicted Remaining Useful Life: {prediction:.2f} hours"

            # Change color based on the prediction value for visual warning
            if prediction < 50:
                prediction_color = '#FF5733' # Red
            elif prediction < 100:
                prediction_color = '#FFC300' # Yellow
            else:
                prediction_color = '#66FF66' # Green

        except Exception as e:
            prediction_text = f"Prediction Error: {e}"

    # The H2 component that will display the prediction text
    prediction_element = html.H2(prediction_text, style={'color': prediction_color})

    return fig, prediction_element


# --- Run the application ---
if __name__ == '__main__':
    print("[Dashboard] Starting the web server...")
    print("[Dashboard] Access it at http://127.0.0.1:8050")
    app.run_server(debug=True)

EOL

echo "--- ✅ Success! ---"
echo "The file 'live_dashboard.py' has been created in 'industrial_iot/phase4/'."
echo "Please follow the instructions to run the full system with the new dashboard."
