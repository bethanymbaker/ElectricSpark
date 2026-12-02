//
//  ElectricSparkTests.m
//  ElectricSparkTests
//
//  Created by Bethany Simmons on 11/22/13.
//  Copyright (c) 2013 Bethany Simmons. All rights reserved.
//
//  The expected numbers below were computed independently (a single-precision Python
//  model of the same force law and merge rule) before being checked against this code.
//

#import <XCTest/XCTest.h>
#import <UIKit/UIKit.h>
#import <math.h>
#import "Particle.h"
#import "Vector2D.h"

// Private simulation methods of ElectricSparkView, exposed for testing.
@interface UIView (ElectricSparkTesting)
- (void)calculateForces;
- (void)calculateDisplacements;
- (Vector2D *)calculateForceOn:(Particle *)p1 dueTo:(Particle *)p2;
@end

@interface ElectricSparkTests : XCTestCase
@end

@implementation ElectricSparkTests

- (Particle *)particle:(NSString *)type x:(float)x y:(float)y
{
    Class cls = NSClassFromString(type);
    XCTAssertNotNil(cls, @"no class named %@", type);
    Particle *particle = [[cls alloc] initWithLocationOfTouch:CGPointMake(x, y)];
    XCTAssertNotNil(particle);
    return particle;
}

// A view not attached to a window, so its timer never runs; the test steps it by hand.
- (UIView *)viewWithParticles:(NSArray *)particles
{
    UIView *view = [[NSClassFromString(@"ElectricSparkView") alloc] initWithFrame:CGRectMake(0, 0, 320, 480)];
    XCTAssertNotNil(view);
    [view setValue:[particles mutableCopy] forKey:@"listOfParticles"];
    return view;
}

- (NSArray *)particlesIn:(UIView *)view
{
    return [view valueForKey:@"listOfParticles"];
}

// Steps until a merge happens or maxSteps is reached. Returns the number of steps in which
// the particles moved before merging (the merge itself happens in the following step), or
// maxSteps if no merge happened.
- (int)step:(UIView *)view upTo:(int)maxSteps
{
    NSUInteger count = [self particlesIn:view].count;
    for (int s = 0; s < maxSteps; s++) {
        [view calculateForces];
        [view calculateDisplacements];
        if ([self particlesIn:view].count != count) {
            return s;
        }
    }
    return maxSteps;
}

- (float)separationIn:(UIView *)view
{
    NSArray *ps = [self particlesIn:view];
    Particle *a = ps[0], *b = ps[1];
    return hypotf(a.displacement.x - b.displacement.x, a.displacement.y - b.displacement.y);
}

#pragma mark - Force law

- (void)testForceMatchesClosedFormLogarithm
{
    UIView *view = [self viewWithParticles:@[]];
    Particle *e = [self particle:@"Electron" x:100 y:200];
    Particle *p = [self particle:@"Proton" x:103 y:200];
    // Force on the electron, toward the proton: -q1 q2 ln(1 + dt/(R1 r)) with R1 = 1, r = 3.
    float expected = -(-1 * 1) * logf(1.0f + 0.25f / (1 * 3.0f));
    Vector2D *f = [view calculateForceOn:e dueTo:p];
    XCTAssertNotNil(f);
    XCTAssertEqualWithAccuracy(f.x, expected, 1e-5);
    XCTAssertEqualWithAccuracy(f.y, 0.0f, 1e-7);
}

- (void)testOppositeChargesAttract
{
    UIView *view = [self viewWithParticles:@[]];
    Vector2D *f = [view calculateForceOn:[self particle:@"Electron" x:100 y:200] dueTo:[self particle:@"Proton" x:130 y:200]];
    XCTAssertGreaterThan(f.x, 0.0f, @"electron should be pulled toward the proton (+x)");
}

- (void)testLikeChargesRepel
{
    UIView *view = [self viewWithParticles:@[]];
    Vector2D *ee = [view calculateForceOn:[self particle:@"Electron" x:100 y:200] dueTo:[self particle:@"Electron" x:130 y:200]];
    Vector2D *pp = [view calculateForceOn:[self particle:@"Proton" x:100 y:200] dueTo:[self particle:@"Proton" x:130 y:200]];
    XCTAssertLessThan(ee.x, 0.0f, @"electrons should push apart");
    XCTAssertLessThan(pp.x, 0.0f, @"protons should push apart");
}

- (void)testNeutronsFeelNoElectricForce
{
    UIView *view = [self viewWithParticles:@[]];
    Particle *n = [self particle:@"Neutron" x:100 y:200];
    XCTAssertEqual(n.charge, 0);
    Vector2D *f = [view calculateForceOn:n dueTo:[self particle:@"Proton" x:110 y:200]];
    XCTAssertNotNil(f);
    XCTAssertEqual(f.x, 0.0f);
    XCTAssertEqual(f.y, 0.0f);
}

#pragma mark - Trajectories (3,000 steps or until merge)

- (void)testElectronAndProtonMergeIntoNeutralParticle
{
    UIView *near = [self viewWithParticles:@[[self particle:@"Electron" x:100 y:200], [self particle:@"Proton" x:103 y:200]]];
    XCTAssertEqual([self step:near upTo:3000], 19);
    Particle *merged = [self particlesIn:near].firstObject;
    XCTAssertEqual([self particlesIn:near].count, 1u);
    XCTAssertEqual(merged.charge, 0);
    XCTAssertEqual(merged.radius, 11);   // same charge and radius as a Neutron

    UIView *far = [self viewWithParticles:@[[self particle:@"Electron" x:100 y:200], [self particle:@"Proton" x:130 y:200]]];
    XCTAssertEqual([self step:far upTo:3000], 1651);
    XCTAssertEqual([self particlesIn:far].count, 1u);
    Particle *farMerged = [self particlesIn:far].firstObject;
    XCTAssertEqual(farMerged.charge, 0);
    XCTAssertEqual(farMerged.radius, 11);
}

- (void)testLikeChargesSeparate
{
    UIView *pp = [self viewWithParticles:@[[self particle:@"Proton" x:100 y:200], [self particle:@"Proton" x:120 y:200]]];
    UIView *ee3 = [self viewWithParticles:@[[self particle:@"Electron" x:100 y:200], [self particle:@"Electron" x:103 y:200]]];
    UIView *ee30 = [self viewWithParticles:@[[self particle:@"Electron" x:100 y:200], [self particle:@"Electron" x:130 y:200]]];
    XCTAssertEqual([self step:pp upTo:3000], 3000);
    XCTAssertEqual([self step:ee3 upTo:3000], 3000);
    XCTAssertEqual([self step:ee30 upTo:3000], 3000);
    XCTAssertEqualWithAccuracy([self separationIn:pp], 26.4547f, 0.01f);
    XCTAssertEqualWithAccuracy([self separationIn:ee3], 54.7498f, 0.01f);
    XCTAssertEqualWithAccuracy([self separationIn:ee30], 62.3880f, 0.01f);
}

#pragma mark - Merging

- (void)testMergeAddsChargeAndRadiusAtWeightedCenter
{
    Particle *e = [self particle:@"Electron" x:0 y:0];
    Particle *p = [self particle:@"Proton" x:11 y:22];
    Particle *ep = [[Particle alloc] initWithParticle:e andParticle:p];
    Particle *pe = [[Particle alloc] initWithParticle:p andParticle:e];
    XCTAssertEqual(ep.charge, 0);
    XCTAssertEqual(ep.radius, 11);
    // (1*(0,0) + 10*(11,22)) / 11 = (10, 20), whichever particle comes first.
    XCTAssertEqualWithAccuracy(ep.displacement.x, 10.0f, 1e-5);
    XCTAssertEqualWithAccuracy(ep.displacement.y, 20.0f, 1e-5);
    XCTAssertEqualWithAccuracy(pe.displacement.x, ep.displacement.x, 1e-5);
    XCTAssertEqualWithAccuracy(pe.displacement.y, ep.displacement.y, 1e-5);
}

- (void)testThreeOverlappingParticlesMergeTogetherWithoutCrashing
{
    UIView *view = [self viewWithParticles:@[[self particle:@"Electron" x:100 y:200],
                                              [self particle:@"Electron" x:100.1f y:200],
                                              [self particle:@"Proton" x:100 y:200.1f]]];
    [view calculateForces];
    [view calculateDisplacements];
    XCTAssertEqual([self particlesIn:view].count, 1u);
    Particle *merged = [self particlesIn:view].firstObject;
    XCTAssertEqual(merged.charge, -1);
    XCTAssertEqual(merged.radius, 12);
}

// 0 overlaps 0.3 and 0.3 overlaps 0.6, but 0 and 0.6 are too far apart to overlap directly.
// All three are linked, so all three merge, in one step, whatever their order in the list.
- (void)testChainOfOverlapsMergesAsOneGroupInAnyOrder
{
    NSArray *orders = @[@[@0.0f, @0.3f, @0.6f], @[@0.6f, @0.0f, @0.3f], @[@0.3f, @0.6f, @0.0f]];
    for (NSArray *xs in orders) {
        NSMutableArray *ps = [NSMutableArray array];
        for (NSNumber *x in xs) {
            [ps addObject:[self particle:@"Electron" x:100 + x.floatValue y:200]];
        }
        UIView *view = [self viewWithParticles:ps];
        [view calculateForces];
        [view calculateDisplacements];
        XCTAssertEqual([self particlesIn:view].count, 1u, @"order %@", xs);
        Particle *merged = [self particlesIn:view].firstObject;
        XCTAssertEqual(merged.charge, -3);
        XCTAssertEqual(merged.radius, 3);
        XCTAssertEqualWithAccuracy(merged.displacement.x, 100.3f, 1e-4);
    }
}

- (void)testMergedParticleKeepsWeightedForce
{
    Particle *e = [self particle:@"Electron" x:0 y:0];
    Particle *p = [self particle:@"Proton" x:0 y:0];
    e.force = [Vector2D withX:11 Y:0];
    p.force = [Vector2D withX:0 Y:-11];
    Particle *merged = [[Particle alloc] initWithParticle:e andParticle:p];
    // (1*(11,0) + 10*(0,-11)) / 11 = (1, -10)
    XCTAssertEqualWithAccuracy(merged.force.x, 1.0f, 1e-5);
    XCTAssertEqualWithAccuracy(merged.force.y, -10.0f, 1e-5);
}

@end
