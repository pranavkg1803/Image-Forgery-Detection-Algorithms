function A = blockMatch(I, t)
    I = im2double(I);
    [M, N] = size(I);
    options = struct;
    options.BlockSize = 16; % block-square window for comparison
    options.BlockStep = 1;
    options.visualize = true;
    options.threshold = t; %0.005; % measures how similar are two patches
    disp(options)
    if options.visualize
        subplot(2,1,1)
        imshow(I)
        title('Forged')
        pause(eps)
    end

    %%%%%%%%%%%%
    %%% Implementation of Block Match Algorithm
    %%%%%%%%%%%%%

    % Initialize mask A
    A = false(M, N);

    % Get block size
    B = options.BlockSize;

    % Step 1: Use ScanningGrid to extract blocks of size B×B from the image
    SGrid = ScanningGrid(I, B, options.BlockStep, 1);

    % Number of blocks
    numBlocks = size(SGrid, 2);

    % Step 2 & 3: Convert each 2D block into a vector and store in table T
    T = zeros(numBlocks, B*B);
    P = zeros(numBlocks, 2);

    for k = 1:numBlocks
        
        block = I(SGrid(:, k));
        % Convert to vector and store in table
        T(k, :) = block(:)';
        
        % Get position of the block (top-left corner)
        [row, col] = ind2sub(size(I), SGrid(1, k));
        P(k, :) = [row, col];
    end

    % Step 5: Sort the table lexicographically
    [T_sorted, idx] = sortrows(T);
    P_sorted = P(idx, :);

    
    for i = 1:(numBlocks-1)
        % Calculate average absolute difference
        diff = mean(abs(T_sorted(i, :) - T_sorted(i+1, :)));
        
        % If difference is below threshold t
        if diff < options.threshold
            % Get positions of the two blocks
            pos1 = P_sorted(i, :);
            pos2 = P_sorted(i+1, :);
            
            % Calculate distance between blocks
            dist = sqrt(sum((pos1 - pos2).^2));
            
            % Skip if blocks are too close (likely part of the same region)
            if dist < B
                continue;
            end
            
            for r = 0:(B-1)
                for c = 0:(B-1)
                    if pos1(1)+r <= M && pos1(2)+c <= N
                        A(pos1(1)+r, pos1(2)+c) = true;
                    end
                    if pos2(1)+r <= M && pos2(2)+c <= N
                        A(pos2(1)+r, pos2(2)+c) = true;
                    end
                end
            end
        end
    end

    if options.visualize
        subplot(2,1,2)
        imshow(imfuse(A,I,'blend','Scaling','joint'))
        title('Detected Patches')
    end
end