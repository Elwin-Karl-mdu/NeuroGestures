function normalizedFeatures = NormalizeFeatures(features, center0, scale0)

    % Input validation
    validateattributes(features, {'numeric'}, ...
        {'row', 'real', 'finite', 'nonempty'});

    validateattributes(center0, {'numeric'}, ...
        {'row', 'real', 'finite', 'nonempty'});

    validateattributes(scale0, {'numeric'}, ...
        {'row', 'real', 'finite', 'nonempty', 'positive'});

    if numel(features) ~= numel(center0) || ...
       numel(features) ~= numel(scale0)

        error('Inputs must contain the same number of features.');
    end

    % Normalize features
    normalizedFeatures = (features - center0) ./ scale0;

end