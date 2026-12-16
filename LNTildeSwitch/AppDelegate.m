//
//  AppDelegate.m
//  LNTildeSwitch
//
//  Created by Leo Natan on 12/16/26.
//

#import "AppDelegate.h"
#import <IOKit/hidsystem/IOHIDLib.h>
#import <IOKit/hidsystem/IOHIDEventSystemClient.h>
#import <IOKit/hidsystem/IOHIDServiceClient.h>
#import <IOKit/hidsystem/IOHIDParameter.h>
#import <IOKit/hid/IOHIDProperties.h>
#import <os/log.h>

static NSString* const LNInputMonitoringSettingsURL = @"x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent";

@implementation AppDelegate
{
	os_log_t _log;
}

- (instancetype)init
{
	self = [super init];

	if(self)
	{
		_log = os_log_create("com.LeoNatan.LNTildeSwitch", "Mapping");
	}

	return self;
}

- (BOOL)_ensureInputMonitoringAccess
{
	if(IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted)
	{
		return YES;
	}

	//Shows the system prompt and adds the app to Settings → Privacy & Security → Input Monitoring.
	if(IOHIDRequestAccess(kIOHIDRequestTypeListenEvent))
	{
		return YES;
	}

	os_log_error(_log, "Input Monitoring access not granted; opening System Settings");
	[NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:LNInputMonitoringSettingsURL]];

	return NO;
}

- (void)_applyKeyMapping
{
	//Maps the ISO section key (§/±, HID 0x64) to grave/tilde (`/~, HID 0x35).
	NSArray* mapping = @[
		@{
			@kIOHIDKeyboardModifierMappingSrcKey: @0x700000064,
			@kIOHIDKeyboardModifierMappingDstKey: @0x700000035,
		},
	];

	IOHIDEventSystemClientRef client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault);
	NSArray* services = CFBridgingRelease(IOHIDEventSystemClientCopyServices(client));

	NSUInteger applied = 0;
	for(id service in services)
	{
		if(IOHIDServiceClientSetProperty((__bridge IOHIDServiceClientRef)service, CFSTR(kIOHIDUserKeyUsageMapKey), (__bridge CFArrayRef)mapping))
		{
			applied += 1;
		}
	}

	CFRelease(client);

	os_log(_log, "Key mapping applied to %lu of %lu services", (unsigned long)applied, (unsigned long)services.count);
}

- (void)applicationDidFinishLaunching:(NSNotification*)aNotification
{
	if([self _ensureInputMonitoringAccess])
	{
		[self _applyKeyMapping];
	}

	[NSApp terminate:nil];
}

@end
