classdef STClipLayer < nnet.layer.Layer & nnet.layer.Formattable
    %STClipLayer  Straight-through clip layer
    %   Forward:  y = clip(x, -DeltaMax, +DeltaMax)
    %   Backward: dx = dy   (identity gradient — ignores the clip)
    %
    % This is the canonical straight-through estimator: gradients flow
    % unmodified through the clip operation, so the network can learn
    % even when the clip is active.

    properties
        DeltaMax  (1,1) single
    end

    methods
        function layer = STClipLayer(deltaMax, name)
            layer.Name        = name;
            layer.Description = sprintf('Straight-through clip ±%g', deltaMax);
            layer.Type        = 'STClip';
            layer.DeltaMax    = single(deltaMax);
        end

        function Z = predict(layer, X)
            % Forward: hard clip to ±DeltaMax
            Z = max(-layer.DeltaMax, min(layer.DeltaMax, X));
        end

        function [Z, memory] = forward(layer, X)
            Z      = max(-layer.DeltaMax, min(layer.DeltaMax, X));
            memory = [];
        end

        function dLdX = backward(layer, ~, ~, dLdZ, ~)
            % Straight-through gradient: pass through unchanged
            dLdX = dLdZ;
        end
    end
end