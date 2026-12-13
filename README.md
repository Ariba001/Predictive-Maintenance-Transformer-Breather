**Digital Twin and Edge AI for Transformer Breather Monitoring**

A MATLAB/Simulink digital twin of a transformer silica gel breather, used to generate data and train a lightweight edge AI model that predicts breather health (Healthy / Warning / Critical) for predictive maintenance.

**Overview**

Transformers breathe through silica gel breathers that absorb moisture. When the gel saturates, moisture degrades the insulating oil and shortens transformer life. This project models that process and detects saturation early from low-cost sensors.

**How it works**
Environment Generator: simulates ambient humidity, temperature and transformer load.
Breather Digital Twin: models gel absorption, Health Index, RUL and risk state.
Virtual Sensors: produce noisy RH, temperature and RGB colour readings.
Signal Processing: 12-sample moving-average filters condition each channel.
TinyML Classifier: predicts the health state from the five filtered signals.
Dashboard: displays signals and predictions.

**Dataset**

An automated MATLAB sweep runs 432 scenarios and logs 19 signals per timestep into one CSV file (digital_twin_full_dataset.csv). The filtered sensor signals are the model inputs and Risk_State is the label.

**Status**
Simulation completed, with 98% classification accuracy.
Integrating real RGB, humidity and temperature sensors to collect real-world data.
Training and quantizing an edge AI model for microcontroller deployment.
