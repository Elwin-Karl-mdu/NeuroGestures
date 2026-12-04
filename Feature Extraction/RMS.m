function feature = RMS(x)
    feature = sqrt(mean(x.^2, 1));
end