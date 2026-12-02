//
//  Particle.m
//  ElectricSpark
//
//  Created by Bethany Simmons on 12/2/13.
//  Copyright (c) 2013 Bethany Simmons. All rights reserved.
//

#import "Particle.h"

@implementation Particle

- (id)initWithLocationOfTouch:(CGPoint)locationOfTouch
{
    self = [super init];
    if (!self) {
        return nil;
    }
    self.displacement = [[Vector2D alloc]initWithX:locationOfTouch.x Y:locationOfTouch.y];
    self.force = [[Vector2D alloc]init];
    return self;
}

- (id)initWithParticle:(Particle *)p1 andParticle:(Particle *)p2
{
    self = [super init];
    if (!self) {
        return nil;
    }
    self.alpha = 1.0f;
    self.charge = [p1 charge]+[p2 charge];
    self.radius = [p1 radius] + [p2 radius];
    self.red = ([p1 alpha]*[p1 red]*[p1 radius]+[p2 alpha]*[p2 red]*[p2 radius])/self.radius;
    self.blue = ([p1 alpha]*[p1 blue]*[p1 radius]+[p2 alpha]*[p2 blue]*[p2 radius])/self.radius;
    self.green = ([p1 alpha]*[p1 green]*[p1 radius]+[p2 alpha]*[p2 green]*[p2 radius])/self.radius;
    // Place the merged particle at the radius-weighted center of the pair, so the result
    // does not depend on which particle happens to come first in the list.
    float w1 = (float)[p1 radius] / self.radius;
    float w2 = (float)[p2 radius] / self.radius;
    self.displacement = [[Vector2D alloc]initWithX:w1*[[p1 displacement]x] + w2*[[p2 displacement]x]
                                                 Y:w1*[[p1 displacement]y] + w2*[[p2 displacement]y]];
    // Carry over this step's forces from other particles, weighted the same way, so a
    // merging pair is not frozen for the step in which it merges.
    self.force = [[Vector2D alloc]initWithX:w1*[[p1 force]x] + w2*[[p2 force]x]
                                          Y:w1*[[p1 force]y] + w2*[[p2 force]y]];
    self.color = [UIColor colorWithRed:self.red green:self.green blue:self.blue alpha:self.alpha];
    return self;
}

@end
