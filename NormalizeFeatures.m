function normalizedFeatures = NormalizeFeatures(features, center0, scale0)

    normalizedFeatures = (features - center0) ./ scale0;

end