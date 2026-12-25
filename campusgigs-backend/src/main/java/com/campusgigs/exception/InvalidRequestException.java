package com.campusgigs.exception;

/** The request is well formed but its values make no sense together. Maps to 400. */
public class InvalidRequestException extends RuntimeException {

    public InvalidRequestException(String message) {
        super(message);
    }
}
