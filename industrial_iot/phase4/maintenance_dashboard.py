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
