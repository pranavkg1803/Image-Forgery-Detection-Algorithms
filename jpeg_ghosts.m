function diffImages = jpeg_ghosts(file, b, minQ, maxQ, stepQ)
    % Read the input image
    originalImg = imread(file);
    
    % Initialize the cell array for difference images
    diffImages = cell(1, maxQ);
    
    % Process each quality level
    for quality = minQ:stepQ:maxQ
        % Compress the image at the current quality
        tempFilename = [tempname, '.jpg'];
        imwrite(originalImg, tempFilename, 'Quality', quality);
        
        % Read the recompressed image
        recompressedImg = imread(tempFilename);
        delete(tempFilename);
        
        % Compute pixel-wise difference
        pixelDiff = abs(double(originalImg) - double(recompressedImg));
        if size(pixelDiff, 3) > 1
            pixelDiff = mean(pixelDiff, 3);  % Average across color channels
        end
        
        % Apply spatial averaging with b×b window
        rows = size(pixelDiff, 1) - b + 1;
        cols = size(pixelDiff, 2) - b + 1;
        diffImg = zeros(rows, cols);
        
        kernel = ones(b, b) / (b*b);  % this allows the file to run way faster
        diffImg = conv2(pixelDiff, kernel, 'valid');
        
        % Normalize the difference image
        if max(diffImg(:)) > 0
            diffImg = diffImg / max(diffImg(:));
        end
        
        % Invert so ghosts appear as dark regions
        diffImg = 1 - diffImg;
        
        % Store in cell array
        diffImages{quality} = diffImg;
    end
end