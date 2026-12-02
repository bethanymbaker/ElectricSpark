//
//  ElectricSparkView.m
//  ElectricSpark
//
//  Created by Bethany Simmons on 11/24/13.
//  Copyright (c) 2013 Bethany Simmons. All rights reserved.
//

#import "ElectricSparkView.h"
#import "Electron.h"
#import "Proton.h"
#import "Vector2D.h"
#import "Particle.h"
#import "Neutron.h"

// Two particles closer than sqrt(0.1) ~ 0.32 points merge into one.
static const float kMergeDistanceSquared = 0.1f;

@interface ElectricSparkView ()
@property (strong, nonatomic) NSMutableArray *listOfParticles;
@property (nonatomic) float deltaT;
@property (nonatomic) int timeSpeedUpFactor;
@property (nonatomic) UITapGestureRecognizer *singleTapRecognizer;
@property (nonatomic) UITapGestureRecognizer *doubleTapRecognizer;
@property (nonatomic) UILongPressGestureRecognizer *longPressRecognizer;
@property int numberOfTaylorSeriesTerms;
@property float particleSize;
@property float timeInterval;
@property (strong, nonatomic) NSTimer *timer;
@property (strong, nonatomic) NSMutableArray *pendingMerges;
@end

@implementation ElectricSparkView

- (id)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _timeSpeedUpFactor = 10;
        _deltaT = 0.25f;
        _timeInterval = _deltaT/_timeSpeedUpFactor;
        _numberOfTaylorSeriesTerms = 10;
        self.backgroundColor = [UIColor whiteColor];
        _listOfParticles = [[NSMutableArray alloc]init];
        _pendingMerges = [[NSMutableArray alloc]init];
        _particleSize = 15.0f;
        _singleTapRecognizer = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(addParticle:)];
        _singleTapRecognizer.delaysTouchesEnded = YES;
        _singleTapRecognizer.numberOfTapsRequired = 1;

        _doubleTapRecognizer = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(addParticle:)];
        _doubleTapRecognizer.numberOfTapsRequired = 2;

        [_singleTapRecognizer requireGestureRecognizerToFail:_doubleTapRecognizer];

        _longPressRecognizer = [[UILongPressGestureRecognizer alloc]initWithTarget:self action:@selector(addParticle:)];
        [_singleTapRecognizer requireGestureRecognizerToFail:_longPressRecognizer];
        [_doubleTapRecognizer requireGestureRecognizerToFail:_longPressRecognizer];

        [self addGestureRecognizer:_singleTapRecognizer];
        [self addGestureRecognizer:_doubleTapRecognizer];
        [self addGestureRecognizer:_longPressRecognizer];
        [self setMultipleTouchEnabled:YES];
    }
    return self;
}
// Run the simulation only while the view is in a window. The timer retains its target,
// so it is invalidated when the view leaves its window; otherwise a discarded view
// would keep stepping (and stay in memory) forever.
- (void)didMoveToWindow
{
    [super didMoveToWindow];
    [self.timer invalidate];
    self.timer = nil;
    if (self.window) {
        self.timer = [NSTimer scheduledTimerWithTimeInterval:_timeInterval target:self selector:@selector(animate) userInfo:nil repeats:YES];
    }
}
- (void)addParticle:(UIGestureRecognizer *)recognizer
{
    CGPoint location = [recognizer locationInView:self];
    Particle *particle = nil;

    if (recognizer.state == UIGestureRecognizerStateEnded) {
        if ([recognizer isEqual:_singleTapRecognizer]) {
            particle = [[Electron alloc]initWithLocationOfTouch:location];
        } else if ([recognizer isEqual:_doubleTapRecognizer]) {
            particle = [[Proton alloc]initWithLocationOfTouch:location];
        } else if ([recognizer isEqual:_longPressRecognizer]) {
            particle = [[Neutron alloc]initWithLocationOfTouch:location];
        }
    }

    if (particle) {
        [_listOfParticles addObject:particle];
        [self setNeedsDisplay];
    }

}
- (void)animate
{
    [self calculateForces];
    [self calculateDisplacements];
    [self setNeedsDisplay];
}
// First-order update: each step's force is added directly to position (there is no velocity).
- (void)calculateDisplacements
{
    for (Particle *particle in _listOfParticles) {
        [particle.displacement add:particle.force];
    }
}
// Every force is computed from the same (pre-step) positions before anything moves.
- (void)calculateForces
{
    for (Particle *p1 in _listOfParticles) {
        Vector2D *force = [[Vector2D alloc]init];
        for (Particle *p2 in _listOfParticles) {
            [force add:[self calculateForceOn:p1 dueTo:p2]];
        }
        p1.force = force;
    }
    [self applyPendingMerges];
}
static NSUInteger findRoot(NSUInteger *parent, NSUInteger i)
{
    while (parent[i] != i) {
        parent[i] = parent[parent[i]];
        i = parent[i];
    }
    return i;
}
// Merges are collected during force calculation and applied here, after enumeration,
// because removing/adding particles while iterating _listOfParticles is not allowed.
// Every group of particles linked by overlapping pairs merges into one particle, so the
// result does not depend on the order of the list.
- (void)applyPendingMerges
{
    if (self.pendingMerges.count == 0) {
        return;
    }
    NSUInteger count = _listOfParticles.count;
    NSUInteger *parent = malloc(count * sizeof(NSUInteger));
    for (NSUInteger i = 0; i < count; i++) {
        parent[i] = i;
    }
    for (NSArray *pair in self.pendingMerges) {
        NSUInteger a = findRoot(parent, [_listOfParticles indexOfObjectIdenticalTo:pair[0]]);
        NSUInteger b = findRoot(parent, [_listOfParticles indexOfObjectIdenticalTo:pair[1]]);
        if (a != b) {
            parent[MAX(a, b)] = MIN(a, b);
        }
    }
    NSMutableArray *merged = [[NSMutableArray alloc]initWithCapacity:count];
    NSMutableDictionary *composites = [[NSMutableDictionary alloc]init];
    for (NSUInteger i = 0; i < count; i++) {
        NSUInteger root = findRoot(parent, i);
        Particle *particle = _listOfParticles[i];
        if (root == i) {
            [merged addObject:particle];
            composites[@(i)] = @(merged.count - 1);
        } else {
            NSUInteger slot = [composites[@(root)] unsignedIntegerValue];
            merged[slot] = [[Particle alloc]initWithParticle:merged[slot] andParticle:particle];
        }
    }
    free(parent);
    _listOfParticles = merged;
    [self.pendingMerges removeAllObjects];
}
// Force on p1 due to p2, along the unit vector from p1 toward p2:
//
//   F = q1 q2 * sum_{n=1..N} (-x)^n / n,   x = dt / (R1 r)
//     -> -q1 q2 ln(1 + x)   as N -> infinity
//
// so opposite charges attract and like charges repel. R1 is the radius of the particle
// feeling the force; far apart, F ~ -q1 q2 dt / (R1 r), so larger particles respond less
// (the radius plays the role of mass). The series converges for x < 1; since particles
// merge before r reaches sqrt(0.1) and every radius is >= 1, x stays below ~0.79 and the
// N = 10 terms agree with the logarithm to better than 1%.
//
// This is the series term as of Dec 18 2013, 12:17 (commit e286166). Later that day:
// 13:25 moved [r normalize], which rescales r in place, inside the loop, so later terms
// would see a distance of 1; 13:42 added an extra factor 1/R1; and 14:01 ("Edited taylor
// series term", tagged v2013-original) rewrote the term as (q1 q2 / n) (-1/R1)^(n+1) (dt/r)^n,
// which reversed the sign, made q1*q2/n integer division (zero for n >= 2 with charges of
// +-1), and dropped to nine terms.
- (Vector2D *)calculateForceOn:(Particle *)p1 dueTo:(Particle *)p2
{
    Vector2D *force = [[Vector2D alloc]init];
    if (p1 != p2) {
        Vector2D *r = [Vector2D sub:[p2 displacement] with:[p1 displacement]];
        if ([r lengthSquared] < kMergeDistanceSquared) {
            // Make new particle (applied after the force loop; see applyPendingMerges)
            [self.pendingMerges addObject:@[p1, p2]];
        } else if ([p1 charge] && [p2 charge]) {
            float rLength = [r length];
            Vector2D *forceDirection = [[r copy] normalize];
            float chargeProduct = (float)[p1 charge] * (float)[p2 charge];
            float x = _deltaT / ([p1 radius] * rLength);
            float forceMagnitude = 0.0f;
            for (int n = 1; n<=_numberOfTaylorSeriesTerms; n++) {
                forceMagnitude += chargeProduct * powf(-x, (float)n) / n;
            }
            force = [Vector2D mult:forceDirection with:forceMagnitude];
        }
    }
    return  force;
}
- (void)drawRect:(CGRect)rect
{
    [self drawParticles];
}
// Every particle is drawn as a circle of the same size, centered on its position.
// (Each particle's color already carries its alpha.)
- (void)drawParticles
{
    CGContextRef context = UIGraphicsGetCurrentContext();
    for (Particle *particle in _listOfParticles) {
        CGContextSetFillColorWithColor(context, particle.color.CGColor);
        //CGContextFillEllipseInRect(context, CGRectMake(particle.displacement.x, particle.displacement.y, particle.radius, particle.radius));
        CGContextFillEllipseInRect(context, CGRectMake(particle.displacement.x - _particleSize/2, particle.displacement.y - _particleSize/2, _particleSize, _particleSize));
    }
}
@end
