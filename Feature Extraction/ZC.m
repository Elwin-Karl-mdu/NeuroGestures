function feature = ZC(x, threshold)

    x1 = x(1:end-1, :);
    x2 = x(2:end, :);

    crossings = (x1 .* x2 < 0);
    valid = abs(x2 - x1) >= threshold;

    feature = sum(crossings & valid, 1);

end