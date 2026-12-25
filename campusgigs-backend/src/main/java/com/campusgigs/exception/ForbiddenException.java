package com.campusgigs.exception;

/** The caller is authenticated but may not do this. Maps to 403. */
public class ForbiddenException extends RuntimeException {

    public ForbiddenException(String message) {
        super(message);
    }
}
