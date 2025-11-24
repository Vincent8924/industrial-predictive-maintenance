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

