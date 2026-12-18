function [gesture, scores] = PredictGesture(features, modelStruct, center0, scale0)

    normalizedFeatures = NormalizeFeatures(features, center0, scale0);

    [gesture, scores] = predict(modelStruct.classifier, normalizedFeatures);

    gesture = string(gesture);

end