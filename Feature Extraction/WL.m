function feature = WL(x)
    feature = sum(abs(diff(x, 1, 1)), 1);
end