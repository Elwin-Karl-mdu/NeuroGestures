
function main_live()

clc;
close all;

%% LOAD RANDOM FOREST
fprintf('Loading Random Forest model...\n');
modelData = load('emgModel.mat');

if ~isfield(modelData, 'modelStruct')
    error('emgModel.mat must contain modelStruct.');
end

modelStruct = modelData.modelStruct;

if ~isfield(modelStruct, 'classifier')
    error('modelStruct must contain classifier.');
end

%% NORMALIZATION SETTINGS

normalizationMethod = 'meanstd';

center0 = [];
scale0 = [];

calibrationComplete = false;

%% START SHIMMER

fprintf('\n====================================\n');
fprintf('       LIVE EMG GESTURE RECOGNITION\n');
fprintf('====================================\n\n');

liveShimmer(@handleCalibration, @handleFeatures);


%% REST CALIBRATION CALLBACK

    function handleCalibration(restFeatures)

        fprintf('\nCalculating personal rest normalization...\n');

        [center0, scale0] = CalibrateNormalization( ...
            restFeatures, normalizationMethod);

        calibrationComplete = true;

        fprintf('\nREST CALIBRATION COMPLETE!\n');
        fprintf('Normalization method: %s\n', normalizationMethod);
        fprintf('Number of rest windows: %d\n', ...
            size(restFeatures, 1));
        fprintf('\nGesture recognition started!\n\n');

    end


%% LIVE FEATURE CALLBACK

    function handleFeatures(features)

        if ~calibrationComplete
            return;
        end

        [gesture, scores] = PredictGesture( ...
            features, modelStruct, center0, scale0);

        for k = 1:numel(gesture)

            gestureName = getGestureName(gesture(k));

            fprintf('Predicted gesture: %s\n', gestureName);

        end

    end


%% CONVERT CLASS NUMBERS TO GESTURE NAMES

    function gestureName = getGestureName(classLabel)

        switch string(classLabel)

            case "1"
                gestureName = "Thumbs up";

            case "2"
                gestureName = "Scissors"

            case "5"
                gestureName = "Open hand";

            case "6"
                gestureName = "Fist";

            case "0"
                gestureName = "Rest";

            otherwise
                gestureName = "Unknown";

        end

    end

end
