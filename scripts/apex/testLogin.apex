try {
    Map<String, Object> result = MemberAuthController.loginMember(
        'test@gmail.com',
        'test123'
    );
    System.debug('Result: ' + result);
} catch(Exception e) {
    System.debug('ERROR: ' + e.getMessage());
    System.debug('LINE: '  + e.getLineNumber());
    System.debug('TYPE: '  + e.getTypeName());
}