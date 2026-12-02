//
//  ElectricSparkViewController.m
//  ElectricSpark
//
//  Created by Bethany Simmons on 11/22/13.
//  Copyright (c) 2013 Bethany Simmons. All rights reserved.
//

#import "ElectricSparkViewController.h"
#import "ElectricSparkView.h"

@interface ElectricSparkViewController ()
@end

@implementation ElectricSparkViewController
// The view is created in code; UIKit sizes it to fill the window.
- (void)loadView
{
    self.view = [[ElectricSparkView alloc]initWithFrame:CGRectZero];
}
- (void)viewDidLoad
{
    [super viewDidLoad];
	// Do any additional setup after loading the view, typically from a nib.
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

@end
