
function [model, results] = Train_AI(features, labels, type, mode)

    % If mode not specified to raw it is filtered
    if nargin < 4 || isempty(mode)
        mode = "Filtered";
    end

    % Check input dimensions
    if isvector(features)
        features = features(:)';
    elseif size(features, 1) == 10 && size(features, 2) ~= 10
        features = features';
    end

    % Check that there are 10 features per sample
    if size(features, 2) ~= 10
        error('Features must contain 10 values per sample.');
    end

    % Convert labels to categorical
    labels = string(labels(:));

    % Check that each sample has one label
    if size(features, 1) ~= numel(labels)
        error('Number of feature samples and labels must match.');
    end

     % Check dataset types

    if isscalar(type)
        type = repmat(string(type), size(features, 1), 1);
    else
        type = string(type(:));
    end

    if numel(type) ~= size(features, 1)
        error('Number of dataset types must match number of samples.');
    end

    validTypes = ["Training", "Validation", "Test"];

    if any(~ismember(type, validTypes))
        error('Invalid dataset type. Use Training, Validation or Test.');
    end

    % Separate datasets

    trainingIdx = type == "Training";
    validationIdx = type == "Validation";
    testIdx = type == "Test";

    trainingFeatures = features(trainingIdx, :);
    trainingLabels = labels(trainingIdx);

    validationFeatures = features(validationIdx, :);
    validationLabels = labels(validationIdx);

    testFeatures = features(testIdx, :);
    testLabels = labels(testIdx);

    if isempty(trainingFeatures)
        error('No Training data available.');
    end

    % Select filename based on mode
    if strcmpi(mode, "Raw")
        filename = 'RF_Raw.mat';

    elseif strcmpi(mode, "Filtered")
        filename = 'RF_Filtered.mat';
    else
        error('Mode must be Raw or Filtered.');
    end

    % Load previous training data if it exists
    if isfile(filename)

        savedData = load(filename);

        if isfield(savedData, 'trainingFeatures') && ...
                isfield(savedData, 'trainingLabels')

            trainingFeatures = [savedData.trainingFeatures; ...
                trainingFeatures];

            trainingLabels = [string(savedData.trainingLabels(:)); ...
                trainingLabels];

        end

    end

    % Train Random Forest

    trainingLabels = categorical(trainingLabels);

    model = TreeBagger(100, features, labels, ...
        'Method', 'classification');

    % Evaluate Validation data

    results = struct();

    if ~isempty(validationFeatures)

        [~, scores] = predict(model, validationFeatures);

        [predictedLabels, ~] = predict(model, validationFeatures);

        results.Validation = evaluateModel( ...
            validationLabels, predictedLabels, ...
            categories(trainingLabels));

        fprintf('\n--- Validation Results ---\n');
        printResults(results.Validation);

    else

        fprintf('\nNo Validation data available.\n');

    end

    % Evaluate Test data

    if ~isempty(testFeatures)

        [predictedLabels, ~] = predict(model, testFeatures);

        results.Test = evaluateModel( ...
            testLabels, predictedLabels, ...
            categories(trainingLabels));

        fprintf('\n--- Test Results ---\n');
        printResults(results.Test);

    else

        fprintf('\nNo Test data available.\n');

    end

    % Save model and all training data
    trainingFeatures = features;
    trainingLabels = labels;

    save(filename, 'model', ...
        'trainingFeatures', 'trainingLabels');
    fprintf('\nModel saved as %s\n', filename);

end
% Helper function: Evaluate model

function result = evaluateModel(trueLabels, predictedLabels, classNames)

    trueLabels = categorical(trueLabels, classNames);
    predictedLabels = categorical(string(predictedLabels), classNames);

    [C, ~] = confusionmat(trueLabels, predictedLabels, ...
        'Order', categorical(classNames));

    result.ConfusionMatrix = C;
    result.Accuracy = sum(diag(C)) / sum(C(:)) * 100;

    result.Precision = diag(C) ./ sum(C, 1)';
    result.Recall = diag(C) ./ sum(C, 2);

    result.Precision(~isfinite(result.Precision)) = 0;
    result.Recall(~isfinite(result.Recall)) = 0;

    result.ClassNames = classNames;

end


% Helper function: Print results

function printResults(result)

    fprintf('Accuracy: %.2f %%\n', result.Accuracy);

    fprintf('\nConfusion Matrix:\n');
    disp(array2table(result.ConfusionMatrix, ...
        'VariableNames', matlab.lang.makeValidName(result.ClassNames), ...
        'RowNames', matlab.lang.makeValidName(result.ClassNames)));

    fprintf('\nPrecision and Recall:\n');

    for i = 1:length(result.ClassNames)

        fprintf('%s: Precision = %.2f %% | Recall = %.2f %%\n', ...
            result.ClassNames{i}, ...
            result.Precision(i) * 100, ...
            result.Recall(i) * 100);

    end

end