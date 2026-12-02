//
//  ElectricSparkAppDelegate.h
//  ElectricSpark
//
//  Created by Bethany Simmons on 11/22/13.
//  Copyright (c) 2013 Bethany Simmons. All rights reserved.
//

#import <UIKit/UIKit.h>

@interface ElectricSparkAppDelegate : UIResponder <UIApplicationDelegate>

@property (strong, nonatomic) UIWindow *window;
@property (strong, nonatomic) UIViewController *electricShockViewController;

@end

// Scene lifecycle (required to launch on current iOS). Builds the same window the
// app delegate built in 2013: an ElectricSparkViewController hosting ElectricSparkView.
@interface ElectricSparkSceneDelegate : UIResponder <UIWindowSceneDelegate>

@property (strong, nonatomic) UIWindow *window;

@end
