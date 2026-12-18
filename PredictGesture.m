function [gesture, scores, history] = PredictGesture( ...
    features, modelStruct, center0, scale0, history, voteWindow)

    % Validate feature count
    if numel(features) ~= modelStruct.numFeatures
        error('The AI model expects %d features, but received %d.', ...
            modelStruct.numFeatures, numel(features));
    end

    % Normalize features
    normalizedFeatures = NormalizeFeatures(features, center0, scale0);

    % Predict gesture
    [rawGesture, scores] = predict( ...
        modelStruct.classifier, normalizedFeatures);

    rawGesture = string(rawGesture);

    % Majority voting
    [gesture, history] = MajorityVoting( ...
        rawGesture, history, voteWindow);

end