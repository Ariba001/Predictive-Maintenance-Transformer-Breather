%% breather_digital_twin_final_sweep.m
% Full pipeline: sweeps the Environment_Generator scenario parameters,
% runs the Breather Digital Twin Simulink model for every scenario,
% logs the time-series of ALL 19 signals across the 5 subsystems, and
% writes one combined CSV dataset (one row per timestep per run).

clear; clc;

%% ---------------- USER SETTINGS -----------------------------------------

modelName = 'Breather_DigitalTwin';   % <-- your .slx model name (no extension)
stopTime  = '50';                     % <-- increased stop time for a richer time-series dataset

% --- SCENARIO PARAMETER RANGES (Environment_Generator) ----------------
useFullFactorial   = true;    % true = test every combination, false = random sample
numRandomScenarios = 50;      % used only if useFullFactorial = false

RH_mean_range       = [30 50 70];      % RH Random Number: Mean (%)
RH_variance_range   = [1 5];           % RH Random Number: Variance

Temp_bias_range     = [20 40 60];      % Temp Sine Wave: Bias (deg C)
Temp_amp_range      = [2 10];          % Temp Sine Wave: Amplitude (deg C)
Temp_freq_range     = [0.01 0.05];     % Temp Sine Wave: Frequency (rad/s)

Load_mean_range     = [20 50 80];      % Load Random Number: Mean (%)
Load_variance_range = [1 5];           % Load Random Number: Variance

% --- SIGNALS TO LOG (Exact names of your To Workspace / Logged blocks) ---
wsVars = { ...
    'RH_ambient', 'Temp_ambient', 'Load_percent', ...
    'Health_Index', 'Absorption_Rate', 'RUL', 'TMRI', 'Risk_State', ...
    'Meaured_RH', 'R_Value', 'G_Value', 'B_Value', 'Meaured_Temp', ...
    'RH_flt', 'R_flt', 'G_flt', 'B_flt', 'Temp_flt', 'Predicted_State' ...
};

outputCsvName = 'digital_twin_full_dataset.csv';

%% ---------------- BUILD THE SCENARIO TABLE ------------------------------

scenarioParamNames = {'RH_mean','RH_variance','Temp_bias','Temp_amp','Temp_freq', ...
                      'Load_mean','Load_variance'};

if useFullFactorial
    [g1,g2,g3,g4,g5,g6,g7] = ndgrid(RH_mean_range, RH_variance_range, ...
        Temp_bias_range, Temp_amp_range, Temp_freq_range, ...
        Load_mean_range, Load_variance_range);
    scenarios = table(g1(:), g2(:), g3(:), g4(:), g5(:), g6(:), g7(:), ...
        'VariableNames', scenarioParamNames);
else
    pick = @(v) v(randi(numel(v), numRandomScenarios, 1));
    scenarios = table(pick(RH_mean_range), pick(RH_variance_range), ...
        pick(Temp_bias_range), pick(Temp_amp_range), pick(Temp_freq_range), ...
        pick(Load_mean_range), pick(Load_variance_range), ...
        'VariableNames', scenarioParamNames);
end

nScenarios = height(scenarios);
fprintf('Running %d total scenarios... Please wait.\n', nScenarios);

%% ---------------- RUN LOOP (writes CSV incrementally) -------------------

load_system(modelName);
fileWritten = false;

for r = 1:nScenarios

    % Push current scenario parameters to base workspace
    for p = 1:numel(scenarioParamNames)
        assignin('base', scenarioParamNames{p}, scenarios.(scenarioParamNames{p})(r));
    end

    % Run simulation and capture output cleanly as a single object
    simOut = sim(modelName, 'StopTime', stopTime, 'ReturnWorkspaceOutputs', 'on'); 

    % Extract time vector from the first logged variable
    firstSignal = simOut.get(wsVars{1});
    timeVec = firstSignal.Time(:);
    nSamples = numel(timeVec);

    % Build a safe cell array of columns to avoid dimension mismatches
    colData = cell(1, 2 + numel(scenarioParamNames) + numel(wsVars));
    
    % 1. RunID and Time
    colData{1} = repmat(r, nSamples, 1);
    colData{2} = timeVec;
    
    % 2. Scenario parameters
    for p = 1:numel(scenarioParamNames)
        colData{2 + p} = repmat(scenarios.(scenarioParamNames{p})(r), nSamples, 1);
    end
    
    % 3. Logged Signals
    offset = 2 + numel(scenarioParamNames);
    for k = 1:numel(wsVars)
        sigObj = simOut.get(wsVars{k});
        colData{offset + k} = sigObj.Data(:);
    end

    % Combine names and build table safely
    varNames = horzcat({'RunID', 'Time'}, scenarioParamNames, wsVars);
    runTable = table(colData{:}, 'VariableNames', varNames);

    % Append to CSV incrementally
    if ~fileWritten
        writetable(runTable, outputCsvName, 'WriteMode', 'overwrite');
        fileWritten = true;
    else
        writetable(runTable, outputCsvName, 'WriteMode', 'append');
    end

    fprintf('Scenario %d/%d done (%d timesteps logged)\n', r, nScenarios, nSamples);
end

fprintf('All done! Large dataset successfully saved to %s\n', outputCsvName);