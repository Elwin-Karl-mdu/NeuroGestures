
function model = Train_AI(features, labels, mode)

    % If mode not specified to raw it is filtered
    if nargin < 3 || isempty(mode)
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
    labels = categorical(labels(:));

    % Check that each sample has one label
    if size(features, 1) ~= numel(labels)
        error('Number of feature samples and labels must match.');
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

        features = [savedData.trainingFeatures; features];
        labels = [savedData.trainingLabels; labels];

    end

    % Train Random Forest
    model = TreeBagger(100, features, labels, ...
        'Method', 'classification');

    % Save model and all training data
    trainingFeatures = features;
    trainingLabels = labels;

    save(filename, 'model', ...
        'trainingFeatures', 'trainingLabels');

end
